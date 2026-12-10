# Contributing to the MQDFramework Mod Template

This file is for the maintainers and contributors of this repository: how the repository is laid out and how to test a change; the release procedure is on the framework site. To use the template, see the [README](README.md) and the [Mod template reference](https://oneautumnmango.github.io/MQDFramework/reference/mod-template.html).

## Releasing the template

The template is released after the framework, by pushing an `X.Y.Z` tag that runs `publish.yml`. The steps, the workflow, the one-time trusted-publishing setup and the expected red `Release` run on a template tag are in [Release the template](https://oneautumnmango.github.io/MQDFramework/how-to/release-the-template.html).

## Template structure

```text
MQDTemplate/
├── .template.config/template.json   template metadata, parameters and flags
├── .gitattributes                   forces LF line endings for *.sh and *.template
├── .gitignore                       build output, libs/ (optional loose DLLs), dist/, *.nupkg, Config.Build.user.props (copied into every scaffold)
├── .config/dotnet-tools.json        pins CSharpier 1.3.0
├── .github/workflows/
│   ├── ci.yml                       format check, build and package (in every scaffolded mod)
│   ├── release.yml                  tag check, CI, GitHub release (in every scaffolded mod)
│   ├── template-test.yml            snapshot tests, scaffold checks and the package check (this repository only, not scaffolded)
│   └── publish.yml                  tests, pack and push of the NuGet package (this repository only, not scaffolded)
├── LICENSE                          MIT; packed at the root of the NuGet package, not copied into a scaffold
├── README.md                        short overview; packed at the root of the NuGet package, not copied into a scaffold
├── CONTRIBUTING.md                  this file (this repository only, not scaffolded and not packed)
├── pack/
│   ├── Directory.Build.props        stops the repository's Directory.Build.props from applying to the package project (this repository only, not scaffolded)
│   └── MQDModding.MQDTemplate.csproj  the NuGet package project: package type Template, version from MinVer (this repository only, not scaffolded)
├── global.json                      pins the .NET SDK (9, roll forward to a later major)
├── Directory.Build.props            imports Config.Build.user.props, finds the game's Managed folder
├── Config.Build.user.props.template copy to Config.Build.user.props: GameDir, ScriptsDeployDir, PluginsDeployDir
├── MyMod.sln                        renamed to <Name>.sln
├── nuget.config                     nuget.org and the BepInEx feed
├── scripts/
│   ├── package.sh                   zip for Nexus Mods (runs check-package.sh)
│   ├── check-package.sh             fails when the zip holds anything but the mod DLL and LICENSE
│   ├── plugin-version.sh            prints PluginVersion
│   ├── check-tag-version.sh         fails when a tag differs from PluginVersion
│   ├── check-template.sh            framework version and tag checks on a scaffold (this repository only, not scaffolded)
│   ├── check-template-package.sh    checks the packed NuGet package: metadata, contents, install and scaffold (this repository only, not scaffolded)
│   └── check-game-refs.sh           GameDir and ManagedDir build checks on a scaffold (this repository only, not scaffolded)
├── tests/                           this repository only, not scaffolded
│   ├── .gitattributes               forces LF line endings for the snapshots
│   ├── .gitignore                   ignores *.received folders
│   ├── Directory.Build.props        stops the repository's Directory.Build.props from applying to the tests (this repository only, not scaffolded)
│   └── Template.Tests/              snapshot tests
│       └── Snapshots/               expected scaffold output, one *.verified folder per scenario
└── MyMod/                           renamed to <Name>/
    ├── MyMod.csproj                 net472, references, deploy targets
    ├── Plugin.cs                    ReloadableMod entry point
    ├── Patches/ExampleModule.cs     example HarmonyModule and patch
    └── README.md                    mod page text
```

## Contribute to this template

Two kinds of checks cover the template. Both need the .NET SDK 9.

**Snapshot tests.** `tests/Template.Tests` scaffolds the template twice (the defaults, and with `--no-tutorial
--library --publicize`) and compares every generated file with the expected output in
`tests/Template.Tests/Snapshots/Snapshot.<Scenario>.verified`. A third test checks that no repository-only file
(`tests/`, `CONTRIBUTING.md`, `check-template.sh`, `check-game-refs.sh`) ends up in a scaffold. Run them from the root of this repository:

```bash
dotnet test tests/Template.Tests -c Release
```

When you change the template on purpose, the test for the changed scenario fails and writes the actual output to a
`*.received` folder next to the `*.verified` one, holding only the files that differ. Review the differences, then
copy the files from the `*.received` folder over the matching `*.verified` folder, delete the `*.received` folder and
commit the result. `tests/.gitignore` keeps `*.received` folders out of Git, and `tests/.gitattributes` forces LF line endings on
the snapshots so they compare equally on Windows.

**Scaffold checks.** `.github/workflows/template-test.yml` runs on every push to `main` and every pull request. Its
`snapshots` job runs the snapshot tests on Ubuntu and Windows. Its `scaffold` job, also on Ubuntu and Windows,
installs the template from the checkout, scaffolds a mod with a non-default name, GUID and description, and runs
`scripts/check-template.sh` (the framework version agrees in the csproj, `Plugin.cs` and the mod README; the tag check
accepts the plugin version and rejects a `v`-prefixed tag), the CSharpier check, a Release build,
`scripts/check-game-refs.sh` (the GameDir and ManagedDir handling and its warnings), packaging, and a check that the zip
contains `BepInEx/plugins/Cool_Mod2/Cool_Mod2.dll`. It then scaffolds a second mod with `--no-tutorial --library` and
checks its formatting and Release build. A third job, `package`, packs `pack/MQDModding.MQDTemplate.csproj`, runs
`scripts/check-template-package.sh` on the package and uploads it as the `template-package-ci` artifact.

To run the scaffold checks locally, run this in Git Bash (or any bash on Linux or macOS) from a clone of this
repository. The scaffold folder must not exist yet; forward slashes keep the paths valid for both `dotnet` and `bash`:

```bash
dotnet new install .
dotnet new mqd-mod --name Cool_Mod2 --guid com.test.coolmod2 --modDescription "Test mod." -o ../scaffold-test
bash scripts/check-template.sh ../scaffold-test Cool_Mod2
(cd ../scaffold-test && dotnet build Cool_Mod2.sln -c Release)
bash scripts/check-game-refs.sh ../scaffold-test Cool_Mod2
```

Each script prints one `FAIL:` line per problem and exits 1 if there is any. Afterwards delete `../scaffold-test` and
run `dotnet new uninstall .` so the template from your working copy does not stay installed.
