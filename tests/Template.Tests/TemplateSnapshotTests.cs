using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.TemplateEngine.Authoring.TemplateVerifier;
using Neovolve.Logging.Xunit;
using Xunit;
using Xunit.Abstractions;

namespace Template.Tests;

public sealed class TemplateSnapshotTests
{
    private const string ShortName = "mqd-mod";

    private static readonly string[] ExcludePatterns = ["**/bin/**", "**/obj/**", "**/libs/**"];

    private readonly ILogger _logger;

    public TemplateSnapshotTests(ITestOutputHelper output)
    {
        _logger = output.BuildLoggerFor<TemplateSnapshotTests>();
    }

    public sealed record NamedTemplateScenario(string Name, string ProjectName, string[] Args)
    {
        public override string ToString() => Name;
    }

    private static readonly string[] DefaultArgs =
    [
        "--guid",
        "com.test.default",
        "--modDescription",
        "Default test.",
    ];

    public static TheoryData<NamedTemplateScenario> Data =>
        new()
        {
            new NamedTemplateScenario("Default", "DefaultTest", DefaultArgs),
            new NamedTemplateScenario(
                "AllFlags",
                "AllFlagsTest",
                [.. DefaultArgs, "--no-tutorial", "--library", "--publicize"]
            ),
        };

    [Theory]
    [MemberData(nameof(Data))]
    public async Task Snapshot(NamedTemplateScenario scenario)
    {
        var options = new TemplateVerifierOptions(ShortName)
        {
            TemplatePath = PathHelper.TemplateRoot,
            TemplateSpecificArgs = ["--name", scenario.ProjectName, .. scenario.Args],
            ScenarioName = scenario.Name,
            DoNotAppendTemplateArgsToScenarioName = true,
            DoNotPrependTemplateNameToScenarioName = true,
            VerificationExcludePatterns = ExcludePatterns,
        };

        await new VerificationEngine(_logger).Execute(Options.Create(options));
    }

    [Fact]
    public async Task ScaffoldContainsNoRepoOnlyFiles()
    {
        var options = new TemplateVerifierOptions(ShortName)
        {
            TemplatePath = PathHelper.TemplateRoot,
            TemplateSpecificArgs = ["--name", "NoDevFilesTest", .. DefaultArgs],
            ScenarioName = "NoDevFiles",
            DoNotAppendTemplateArgsToScenarioName = true,
            DoNotPrependTemplateNameToScenarioName = true,
            VerificationExcludePatterns = ExcludePatterns,
        }.WithCustomDirectoryVerifier(
            (contentDirectory, _) =>
            {
                var offenders = Directory
                    .EnumerateFiles(contentDirectory, "*", SearchOption.AllDirectories)
                    .Select(f =>
                        Path.GetRelativePath(contentDirectory, f)
                            .Replace(Path.DirectorySeparatorChar, '/')
                    )
                    .Where(f =>
                        f.StartsWith("tests/", StringComparison.Ordinal)
                        || f.Contains("/tests/", StringComparison.Ordinal)
                        || f.StartsWith(".superpowers/", StringComparison.Ordinal)
                        || f.StartsWith("pack/", StringComparison.Ordinal)
                        || f.StartsWith("nupkg/", StringComparison.Ordinal)
                        || f.EndsWith(".nupkg", StringComparison.Ordinal)
                        || f == "LICENSE"
                        || f == "CONTRIBUTING.md"
                        || f == ".github/workflows/publish.yml"
                        || Path.GetFileName(f)
                            is "check-template.sh"
                                or "check-game-refs.sh"
                                or "check-template-package.sh"
                    )
                    .ToList();
                Assert.Empty(offenders);
                return Task.CompletedTask;
            }
        );

        await new VerificationEngine(_logger).Execute(Options.Create(options));
    }

    [Fact]
    public async Task ScaffoldReferencesFrameworkThroughPackage()
    {
        var options = new TemplateVerifierOptions(ShortName)
        {
            TemplatePath = PathHelper.TemplateRoot,
            TemplateSpecificArgs = ["--name", "PkgRefTest", .. DefaultArgs],
            ScenarioName = "PkgRef",
            DoNotAppendTemplateArgsToScenarioName = true,
            DoNotPrependTemplateNameToScenarioName = true,
            VerificationExcludePatterns = ExcludePatterns,
        }.WithCustomDirectoryVerifier(
            (contentDirectory, _) =>
            {
                var csproj = Directory
                    .EnumerateFiles(
                        contentDirectory,
                        "PkgRefTest.csproj",
                        SearchOption.AllDirectories
                    )
                    .Single();
                var text = File.ReadAllText(csproj);
                var normalised = System.Text.RegularExpressions.Regex.Replace(text, @"\s+", " ");
                Assert.DoesNotContain("FetchMQDFramework", text);
                Assert.DoesNotContain("DownloadFile", text);
                Assert.Contains(
                    "<PackageReference Include=\"MQDModding.MQDFramework\" Version=\"$(MQDFrameworkVersion)\"",
                    normalised
                );
                Assert.Contains("HintPath>$(MQDLibsDir)MQDFramework.dll", text);
                return Task.CompletedTask;
            }
        );

        await new VerificationEngine(_logger).Execute(Options.Create(options));
    }
}
