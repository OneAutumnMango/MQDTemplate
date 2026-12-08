# MQDFramework Mod Template

A `dotnet new` template for hot-reloadable [BepInEx 5](https://github.com/BepInEx/BepInEx) mods built on
[MQDFramework](https://github.com/OneAutumnMango/MQDFramework) (docs: <https://oneautumnmango.github.io/MQDFramework/>).

## What you get

A scaffolded mod derives from `ReloadableMod`, registers an overlay entry, loads one example Harmony module and can
check the game build. It compiles with no game files: the build downloads the framework DLLs on first use. It also
comes with a GitHub Actions setup that builds the mod on every push and pull request and, when you push a version
tag, publishes a ready-to-upload zip as a GitHub release.

## Quick start

Prerequisites: the [.NET SDK](https://dotnet.microsoft.com/download) (9.0 or later), Git, and internet access
(the first build downloads the framework DLLs).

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
  `BepInEx\scripts` folder, where ScriptEngine reloads it:

  ```powershell
  dotnet build -p:ScriptsDeployDir="C:\...\MQD\BepInEx\scripts"
  ```

- **Normal plugin install.** Copies `CoolMod.dll` to `BepInEx\plugins\CoolMod\`:

  ```powershell
  dotnet build -p:PluginsDeployDir="C:\...\MQD\BepInEx\plugins"
  ```

To keep the path out of the command line, put it in a gitignored `CoolMod/CoolMod.csproj.user` file:

```xml
<Project>
  <PropertyGroup>
    <ScriptsDeployDir>C:\...\MQD\BepInEx\scripts</ScriptsDeployDir>
  </PropertyGroup>
</Project>
```

The log (`BepInEx\LogOutput.log`) shows `CoolMod v1.0.0 ready.`; press F6 in the game to open the overlay and find
the "CoolMod" section.

## Framework DLLs

The mod compiles against `MQDFramework.dll` and `MQDFramework.Core.dll`. The first build downloads them from the
[MQDFramework release](https://github.com/OneAutumnMango/MQDFramework/releases) into `libs/<version>/`
(gitignored, never committed), along with their XML docs for IntelliSense. Nothing to install by hand.

To use your own build of the framework, set `MQDLibsDir` to a folder holding both DLLs, for example
`dotnet build -p:MQDLibsDir=C:\src\MQDFramework\src\MQDFramework\bin\Release\net472\` (the trailing backslash is
required: the project appends the file name directly). Nothing is downloaded when the files are there.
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
`GITHUB_TOKEN`; no secrets are needed. On GitHub, `ci.yml` and `template-test.yml` have passed in this repository (2026-12-08); `release.yml` has not yet run on a real tag.

- **`ci.yml`** runs on every push to `main` or `master`, every pull request and on demand. It builds the solution in Release,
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
check the release workflow runs. The generated CI runs on `ubuntu-latest`; to build on Windows instead, change the
`runs-on` line of `ci.yml` to `windows-latest`. See
[Set up CI for your mod](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-ci-for-your-mod.html) for details.

## Update the framework version

Change the version in three places, all to the same number:

1. `MQDFrameworkVersion` in `CoolMod/CoolMod.csproj`. The next build downloads that release into its own `libs/<version>/` folder.
2. The version in `[BepInDependency("com.mqdframework.core", "0.1.2")]` in `CoolMod/Plugin.cs`. BepInEx refuses to
   load the mod when an older framework is installed.
3. The `MQDFramework ... or later` requirement line in `CoolMod/README.md`.

## Template structure

```text
MQDTemplate/
├── .template.config/template.json   template metadata and parameters
├── .gitattributes                   forces LF line endings for the shell scripts
├── .gitignore                       build output, libs/, dist/ (copied into every scaffold)
├── .github/workflows/
│   ├── ci.yml                       build and package (in every scaffolded mod)
│   ├── release.yml                  tag check, CI, GitHub release (in every scaffolded mod)
│   └── template-test.yml            template self-test (this repository only, not scaffolded)
├── MyMod.sln                        renamed to <Name>.sln
├── nuget.config                     nuget.org and the BepInEx feed
├── scripts/
│   ├── package.sh                   zip for Nexus Mods
│   ├── plugin-version.sh            prints PluginVersion
│   ├── check-tag-version.sh         fails when a tag differs from PluginVersion
│   └── check-template.sh            scaffold checks (this repository only, not scaffolded)
└── MyMod/                           renamed to <Name>/
    ├── MyMod.csproj                 net472, references, deploy targets
    ├── Plugin.cs                    ReloadableMod entry point
    ├── Patches/ExampleModule.cs     example HarmonyModule and patch
    └── README.md                    mod page text
```

## Contribute to this template

`.github/workflows/template-test.yml` runs on every push to `main` and every pull request, on Ubuntu and Windows. It
installs the template from the checkout, scaffolds a mod with a non-default name, GUID and description, runs
`scripts/check-template.sh` on it, then builds and packages it and checks that the zip contains
`BepInEx/plugins/Cool_Mod2/Cool_Mod2.dll`. `check-template.sh` asserts that no `MyMod` or `com.author.mymod` is left,
that the GUID and description were applied, that the workflow files are present, that the framework version agrees in the csproj,
`Plugin.cs` and the mod README, and that the tag check accepts the plugin version and rejects a `v`-prefixed tag.

To run the same check locally, run this in Git Bash (or any bash on Linux or macOS) from a clone of this repository.
The scaffold folder must not exist yet; forward slashes keep the paths valid for both `dotnet` and `bash`:

```bash
dotnet new install .
dotnet new mqd-mod --name Cool_Mod2 --guid com.test.coolmod2 --modDescription "Test mod." -o ../scaffold-test
bash scripts/check-template.sh ../scaffold-test Cool_Mod2 com.test.coolmod2 "Test mod."
```

The script prints one `FAIL:` line per problem and exits 1 if there is any. Afterwards delete `../scaffold-test` and
run `dotnet new uninstall .` so the template from your working copy does not stay installed.

## License

MIT
