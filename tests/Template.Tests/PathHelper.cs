namespace Template.Tests;

internal static class PathHelper
{
    /// <summary>Walks up from the test assembly until a folder containing .template.config is found.</summary>
    public static string TemplateRoot { get; } = FindTemplateRoot();

    private static string FindTemplateRoot()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir != null)
        {
            if (Directory.Exists(Path.Combine(dir.FullName, ".template.config")))
            {
                return dir.FullName;
            }
            dir = dir.Parent;
        }
        throw new InvalidOperationException(
            "Could not find .template.config above " + AppContext.BaseDirectory
        );
    }
}
