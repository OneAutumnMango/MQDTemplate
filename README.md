# MQDFramework Mod Template

A `dotnet new` template for hot-reloadable [BepInEx 5](https://github.com/BepInEx/BepInEx) mods built on
[MQDFramework](https://github.com/OneAutumnMango/MQDFramework) (docs: <https://oneautumnmango.github.io/MQDFramework/>).

A scaffolded mod derives from `ReloadableMod`, registers an overlay section, loads one example Harmony
module and can check the game build. It compiles with no game files.

## Quick start

**1. Install the template (once).** `dotnet new` cannot install straight from a Git URL, so clone the repo and
install the folder:

```powershell
git clone https://github.com/OneAutumnMango/MQD-template.git
dotnet new install .\MQD-template
```

Keep the clone where it is: `dotnet new` reads the template from that folder. To update later, `git pull` and run
the install command again.

**2. Create a mod.** Run this in the folder where you keep your projects:

```powershell
dotnet new mqd-mod --name CoolMod --guid com.yourname.coolmod --modDescription "Adds cool things to the game."
cd CoolMod
dotnet build
```

The first build downloads the framework DLLs (see [Framework DLLs](#framework-dlls)), so it needs internet once.

| Parameter | Default | Replaces |
| --- | --- | --- |
| `--name` | _(required)_ | `MyMod` everywhere: folder, solution, project, namespace, class (`MyModPlugin`), assembly and plugin name |
| `--guid` | `com.author.mymod` | the plugin GUID in `Plugin.cs` |
| `--modDescription` | `A short description of your mod.` | the overlay description in `Plugin.cs` |

Uninstall with `dotnet new uninstall` followed by the path of the clone.

## Framework DLLs

The mod compiles against `MQDFramework.dll` and `MQDFramework.Core.dll`. The first build downloads them from the
[MQDFramework release](https://github.com/OneAutumnMango/MQDFramework/releases) into `libs/<version>/`
(gitignored, never committed), along with their XML docs for IntelliSense. Nothing to install by hand.

- **Change the version:** edit `MQDFrameworkVersion` in `CoolMod/CoolMod.csproj`; the next build fetches that
  release into its own folder. Raise the `[BepInDependency("com.mqdframework.core", "0.1.1")]` version in
  `Plugin.cs` to match when you need newer framework features: BepInEx refuses to load the mod when an older
  framework is installed.
- **Use your own build of the framework:** set `MQDLibsDir` to a folder holding both DLLs, for example
  `dotnet build -p:MQDLibsDir=C:\src\MQDFramework\artifacts\`. Nothing is downloaded when the files are there.

## Build

```powershell
dotnet build CoolMod.sln -c Release
```

Output: `CoolMod/bin/Release/net472/CoolMod.dll`. The project targets `net472` because a Unity 2018.4 game may
ship no `netstandard.dll`. When the real game's Unity version and runtime profile are known, edit `UnityVersion`
and `TargetFramework` in `CoolMod/CoolMod.csproj`.

## Run in the game

Install BepInEx 5 and the framework first (see
[Install BepInEx and the framework](https://oneautumnmango.github.io/MQDFramework/how-to/install-framework.html)).
Then either:

- **Hot reload (recommended while developing).** Set up ScriptEngine as described in
  [Set up hot reload](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-hot-reload.html) (the framework
  DLLs must also be in `BepInEx/core`). Point the build at the game's `BepInEx/scripts` folder so every build
  is copied there with its `.pdb`:

  ```powershell
  dotnet build -p:ScriptsDeployDir="C:\...\MQD\BepInEx\scripts"
  ```

- **Normal plugin install.** Copy `CoolMod.dll` to `BepInEx/plugins/CoolMod/`, or build with
  `-p:PluginsDeployDir="C:\...\MQD\BepInEx\plugins"`.

To keep the path out of the command line, put it in a gitignored `CoolMod/CoolMod.csproj.user` file:

```xml
<Project>
  <PropertyGroup>
    <ScriptsDeployDir>C:\...\MQD\BepInEx\scripts</ScriptsDeployDir>
  </PropertyGroup>
</Project>
```

The log (`BepInEx/LogOutput.log`) shows `CoolMod v1.0.0 ready.`; press F6 in the game to open the overlay and find
the "CoolMod" section.

## Make it yours

| Item | File | Action |
| --- | --- | --- |
| `ExpectedGameVersion` | `Plugin.cs` | Set to the game's `Application.version` once known (empty = no check) |
| `ExampleModule`, `ExamplePatch`, `ExampleTarget` | `Patches/ExampleModule.cs` | Replace the stub target with a real game method after decompiling the game, or delete the file and `LoadExampleModule` |
| Overlay UI | `DrawUI` in `Plugin.cs` | Add widgets with `UIComponents` |
| Page text | `CoolMod/README.md` | Fill in the placeholders (used for the Nexus page) |
| Version | `PluginVersion` in `Plugin.cs` | Bump before each release |

Keep the plugin GUID and the mod name the same between builds, and release resources in `OnBeforeCleanup`. See
[Make a mod reload-safe](https://oneautumnmango.github.io/MQDFramework/how-to/make-a-mod-reload-safe.html).

## Package for Nexus Mods

```bash
dotnet build CoolMod.sln -c Release
bash scripts/package.sh 1.0.0 dist
```

This writes `dist/CoolMod-1.0.0-BepInEx.zip` with the layout `BepInEx/plugins/CoolMod/CoolMod.dll` (plus a
`LICENSE` file when the repository has one). Upload it by hand on the mod's Nexus page (Nexus has no publishing
command-line tool) and list BepInEx 5 and MQDFramework as requirements. Make sure the zip contains no game files.

## Template structure

```text
MQD-template/
├── .template.config/template.json   template metadata and parameters
├── MyMod.sln                        renamed to <Name>.sln
├── nuget.config                     nuget.org and the BepInEx feed
├── scripts/package.sh               zip for Nexus Mods
└── MyMod/                           renamed to <Name>/
    ├── MyMod.csproj                 net472, references, deploy targets
    ├── Plugin.cs                    ReloadableMod entry point
    ├── Patches/ExampleModule.cs     example HarmonyModule and patch
    └── README.md                    mod page text
```

## License

MIT
