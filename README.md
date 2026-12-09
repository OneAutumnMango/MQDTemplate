# MQDFramework Mod Template

A `dotnet new` template for hot-reloadable [BepInEx 5](https://github.com/BepInEx/BepInEx) mods built on
[MQDFramework](https://github.com/OneAutumnMango/MQDFramework) (docs: <https://oneautumnmango.github.io/MQDFramework/>).

## What you get

A scaffolded mod derives from `ReloadableMod`, registers an overlay entry, loads one example Harmony module and can
check the game build. It compiles with no game files: the framework comes from NuGet. It also
comes with a GitHub Actions setup that builds the mod on every push and pull request and, when you push a version
tag, publishes a ready-to-upload zip as a GitHub release.

## Quick start

Prerequisites: the [.NET SDK](https://dotnet.microsoft.com/download) (9.0 or later), Git, and internet access
(the first build restores the framework from NuGet).

**1. Install the template (once).** `dotnet new` cannot install straight from a Git URL, so clone the template
repository and install the folder:

```powershell
git clone https://github.com/OneAutumnMango/MQDTemplate.git
dotnet new install .\MQDTemplate
```

Keep the clone where it is: `dotnet new` reads the template from that folder. To update later, `git pull` and run
the install command again. Uninstall with `dotnet new uninstall` followed by the path of the clone.

If `dotnet new mqd-mod` reports that installed templates are conflicting, another template with the same short name
(for example an older one) is installed. Run `dotnet new list mqd-mod` to see which, then
`dotnet new uninstall <path of that template>` to remove it. `dotnet new` cannot pick between two templates that share
a short name.

**2. Create a mod.** Run this in the folder where you keep your projects:

```powershell
dotnet new mqd-mod --name CoolMod --guid com.yourname.coolmod --modDescription "Adds cool things to the game."
```

| Parameter | Default | Replaces |
| --- | --- | --- |
| `--name` | _(required)_ | `MyMod` everywhere: folder, solution, project, namespace, class (`MyModPlugin`), assembly and plugin name. It must be a valid C# identifier (letters, digits, underscores, not starting with a digit): `3dMod` or `Cool-Mod` scaffold a project that does not build |
| `--guid` | `com.author.mymod` | the plugin GUID in `Plugin.cs` |
| `--modDescription` | `A short description of your mod.` | the overlay description in `Plugin.cs` |
| `--no-tutorial` | `false` | when given, leaves the explanatory comments out of the generated project files and example code (XML doc comments are kept) |
| `--library` | `false` | when given, adds NuGet package metadata to the mod project so it can be packed as a library (`IsPackable`, `PackageId`, licence and README; fill in `Authors`, `Description` and `RepositoryUrl`). The build does not pack or publish anything |
| `--publicize` | `false` | when given, publicizes `Assembly-CSharp` so internal game members can be used. It takes effect only when a game folder resolves, see [Reference the real game](#reference-the-real-game) |

The three flags are switches: add them to the command to turn them on, for example
`dotnet new mqd-mod --name CoolMod --guid com.yourname.coolmod --modDescription "Adds cool things." --no-tutorial --library`.

**3. Build it.**

```powershell
cd CoolMod
dotnet build CoolMod.sln -c Release
```

Output: `CoolMod\bin\Release\net472\CoolMod.dll` (inside the scaffolded folder). The project targets `net472` because a Unity 2018.4 game may
ship no `netstandard.dll`. When the real game's Unity version and runtime profile are known, edit `UnityVersion`
and `TargetFramework` in `CoolMod/CoolMod.csproj`.

## Run it in a game

Install BepInEx 5 and the framework first ([Install BepInEx and the framework](https://oneautumnmango.github.io/MQDFramework/how-to/install-framework.html)),
then set up reload-while-running ([Set up hot reload](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-hot-reload.html)).
For a guided walk through the whole loop with this template, follow the
[Make a mod from the template](https://oneautumnmango.github.io/MQDFramework/tutorials/mod-from-template.html) tutorial.

Deploy folders are specific to this template. Point the build at the game, and every build is copied there:

- **Hot reload (recommended while developing).** Copies `CoolMod.dll` and its `.pdb` into the game's
  `BepInEx\scripts` folder, where ScriptEngine reloads it (`ScriptsDeployDir`).
- **Normal plugin install.** Copies `CoolMod.dll` to `BepInEx\plugins\CoolMod\` (`PluginsDeployDir`).

Each copy happens only when its folder exists. To set the folders once per machine, copy
`Config.Build.user.props.template` in the root of your mod to `Config.Build.user.props` (the copy is gitignored)
and edit the paths:

```powershell
Copy-Item Config.Build.user.props.template Config.Build.user.props
```

```xml
<Project>
  <PropertyGroup>
    <GameDir>C:\...\MQD</GameDir>
    <ScriptsDeployDir>C:\...\MQD\BepInEx\scripts</ScriptsDeployDir>
    <!-- Use ScriptsDeployDir or PluginsDeployDir, not both.
    <PluginsDeployDir>C:\...\MQD\BepInEx\plugins</PluginsDeployDir>
    -->
  </PropertyGroup>
</Project>
```

Set only one of the two deploy folders. With both set, the mod is installed in `BepInEx\scripts` and in
`BepInEx\plugins\CoolMod\`, BepInEx loads it twice, and the build warns about it. Keep `ScriptsDeployDir` while
developing and use `PluginsDeployDir` for a normal install.

All properties are optional (`GameDir` is explained in [Reference the real game](#reference-the-real-game);
`ManagedDir` can be added there as well). You can also pass any of them for a single build:

```powershell
dotnet build -p:ScriptsDeployDir="C:\...\MQD\BepInEx\scripts"
dotnet build -p:PluginsDeployDir="C:\...\MQD\BepInEx\plugins"
```

The log (`BepInEx\LogOutput.log`) shows `CoolMod v1.0.0 ready.`; press F6 in the game to open the overlay and find
the "CoolMod" section.

## Reference the real game

By default the mod compiles against the `UnityEngine.Modules` stub package, which needs no game files. To compile
against the game's own DLLs (for example to call game code after decompiling it), set `GameDir` to the game's install
folder, in `Config.Build.user.props` or with `-p:GameDir="C:\...\MQD"`:

- When `ManagedDir` holds a `UnityEngine.dll`, the build references the DLLs in it in place with `Private=false`, so they are never
  copied to your output or into the release zip, and the stubs are dropped. Runtime and framework assemblies
  (`Mono*`, `System*`, `mscorlib`, `netstandard`) are skipped.
- `ManagedDir` defaults to the `*_Data\Managed` folder under `GameDir`, found when there is exactly one `*_Data` folder.
  Set `ManagedDir` yourself (with or without a trailing slash) to override that.
- When no `ManagedDir` resolves, the build uses the stubs and says why with a warning. It never fails because of this:
  - `GameDir is set but no *_Data/Managed folder was found under it; building against the UnityEngine.Modules stubs.`
  - `GameDir contains more than one *_Data/Managed folder; set ManagedDir explicitly. Building against the UnityEngine.Modules stubs.`
  - `ManagedDir is set but the folder does not exist; building against the UnityEngine.Modules stubs.`
  - `ManagedDir exists but contains no UnityEngine.dll; building against the UnityEngine.Modules stubs.` (the folder is not the game's `*_Data\Managed` folder)
- A scaffold made with `--publicize` publicizes `Assembly-CSharp` (through `BepInEx.AssemblyPublicizer.MSBuild`) when a
  game folder resolves, so its internal members compile. Without a resolved `ManagedDir` the flag has no effect.

The game's DLLs are never part of this repository or of a release zip.

## Framework package

The mod compiles against `MQDFramework.dll` and `MQDFramework.Core.dll`, which come from the
[MQDFramework NuGet package](https://www.nuget.org/packages/MQDFramework) through a `PackageReference` with
`ExcludeAssets="runtime"`: compile-time only, so nothing is copied into your output (BepInEx loads the runtime copy from
`BepInEx/plugins/MQDFramework/`). The XML docs ship in the package for IntelliSense. Nothing to install by hand.

To use loose DLLs instead (for example your own build of the framework), set `MQDLibsDir` to a folder holding both
DLLs, on the command line or in `Config.Build.user.props`, for example
`dotnet build -p:MQDLibsDir=C:\src\MQDFramework\src\MQDFramework\bin\Release\net472\` (the trailing backslash is
required: the project appends the file name directly). With `MQDLibsDir` set the package is not referenced.
`MQDLibsDir` is empty by default, and `libs/` stays gitignored for a folder you keep in the repository.
To change the framework version, see [Update the framework version](#update-the-framework-version).

## Make it yours

| Item | File | Action |
| --- | --- | --- |
| `ExpectedGameVersion` | `Plugin.cs` | Set to the game's `Application.version` once known (empty = no check). Copy it from the `Game version <x>` line in `BepInEx/LogOutput.log`; it may differ from the version the game displays (MageQuit logs 1.0.0.42 while its menu shows 2.4.7) |
| `ExampleModule`, `ExamplePatch`, `ExampleTarget` | `Patches/ExampleModule.cs` | Replace the stub target with a real game method after decompiling the game, or delete the file and `LoadExampleModule` |
| Overlay UI | `DrawUI` in `Plugin.cs` | Add widgets with `UIComponents` |
| Page text | `CoolMod/README.md` | Fill in the placeholders (used for the Nexus page) |
| Version | `PluginVersion` in `Plugin.cs` | Bump before each release |

Keep the plugin GUID and the mod name the same between builds, and release resources in `OnBeforeCleanup`. See
[Make a mod reload-safe](https://oneautumnmango.github.io/MQDFramework/how-to/make-a-mod-reload-safe.html).

## Continuous integration

The scaffold includes two GitHub Actions workflows in `.github/workflows/`. They use only the default
`GITHUB_TOKEN`; no secrets are needed. On GitHub, `ci.yml` and `template-test.yml` passed in this repository before the 2026-12-09 changes; the new `snapshots` job, the CSharpier steps and the flag scaffold have not run on GitHub yet, and `release.yml` has not yet run on a real tag.

- **`ci.yml`** runs on every push to `main` or `master`, every pull request and on demand. It checks the code format
  with CSharpier (`dotnet tool restore` then `dotnet csharpier check .`), builds the solution in Release,
  packages it with `scripts/package.sh` and uploads the zip as the `package` workflow artifact.
- **`release.yml`** runs when you push a version tag (`X.Y.Z`; a tag such as `1.0` starts nothing). It first checks that the tag equals `PluginVersion` in `Plugin.cs`,
  then runs `ci.yml`, then publishes the zip as a GitHub release with generated notes. Run by hand
  (`workflow_dispatch`), even from a tag, it only builds and uploads the `package` artifact and publishes nothing.
  Re-running a tag's workflow updates the existing release instead of failing.

Release steps. Tags are exactly `X.Y.Z` with no `v` prefix:

1. Bump `PluginVersion` in `CoolMod/Plugin.cs` (for example `"1.0.1"`).
2. Commit the change.
3. Tag and push:

   ```powershell
   git tag 1.0.1
   git push origin 1.0.1
   ```

The zip, `CoolMod-1.0.1-BepInEx.zip`, appears under the repository's **Releases** page. It holds
`BepInEx/plugins/CoolMod/CoolMod.dll` (plus `LICENSE` when the repository has one) and no game files. Download it from
there to upload to Nexus Mods by hand (Nexus has no publishing command-line tool), and list BepInEx 5 and MQDFramework
as requirements.

To package locally without GitHub, run this in Git Bash (the scripts are bash scripts and need Python 3 for the zip):

```bash
dotnet build CoolMod.sln -c Release
bash scripts/package.sh 1.0.0 dist
```

`scripts/plugin-version.sh` prints the current `PluginVersion`, and `scripts/check-tag-version.sh <tag>` is the tag
check the release workflow runs. `package.sh` ends by running `scripts/check-package.sh`, which fails when the zip
holds anything other than `BepInEx/plugins/<Name>/<Name>.dll` and `LICENSE`. The generated CI runs on `ubuntu-latest`; to build on Windows instead, change the
`runs-on` line of `ci.yml` to `windows-latest`. See
[Set up CI for your mod](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-ci-for-your-mod.html) for details.

## Formatting and the SDK pin

The scaffold pins the .NET SDK in `global.json` (SDK 9, rolling forward to a later major version) and the formatter
in `.config/dotnet-tools.json` (CSharpier 1.3.0). CI fails on badly formatted code. Check and fix locally from the
root of your mod:

```powershell
dotnet tool restore
dotnet csharpier check .
dotnet csharpier format .
```

## Update the framework version

Change the version in three places, all to the same number:

1. `MQDFrameworkVersion` in `CoolMod/CoolMod.csproj`. The next restore fetches that package version from NuGet.
2. The version in `[BepInDependency("com.mqdframework.core", "0.2.0")]` in `CoolMod/Plugin.cs`. BepInEx refuses to
   load the mod when an older framework is installed.
3. The `MQDFramework ... or later` requirement line in `CoolMod/README.md`.

## Template structure

```text
MQDTemplate/
├── .template.config/template.json   template metadata, parameters and flags
├── .gitattributes                   forces LF line endings for *.sh and *.template files
├── .gitignore                       build output, libs/ (optional loose DLLs), dist/, Config.Build.user.props (copied into every scaffold)
├── .config/dotnet-tools.json        pins CSharpier 1.3.0
├── .github/workflows/
│   ├── ci.yml                       format check, build and package (in every scaffolded mod)
│   ├── release.yml                  tag check, CI, GitHub release (in every scaffolded mod)
│   └── template-test.yml            snapshot tests and scaffold checks (this repository only, not scaffolded)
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
│   └── check-game-refs.sh           GameDir and ManagedDir build checks on a scaffold (this repository only, not scaffolded)
├── tests/                           this repository only, not scaffolded
│   ├── .gitattributes               forces LF line endings for the snapshots
│   ├── .gitignore                   ignores *.received folders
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
(`tests/`, `check-template.sh`, `check-game-refs.sh`) ends up in a scaffold. Run them from the root of this repository:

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
checks its formatting and Release build.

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

## License

MIT
