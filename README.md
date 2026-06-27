# MQDAPI Mod Template

A `dotnet new` template for creating [BepInEx 5](https://github.com/BepInEx/BepInEx) mods
for MQD using the [MQDAPI](https://github.com/YOUR_ORG/MQDAPI) framework.

---

## Quick start

### 1. Install the template

```bash
dotnet new install /path/to/MQD-template
```

Once MQDAPI publishes this template to NuGet, the install will be:

```bash
dotnet new install MQDModding.ModTemplate
```

### 2. Scaffold a new mod

```bash
dotnet new mqd-mod --name CoolMod
```

This creates a `CoolMod/` folder with all occurrences of `MyMod` replaced with `CoolMod`
— project name, namespace, class name, assembly name, solution file, and Thunderstore
package name.

### 3. Fill in the remaining parameters (optional, can edit files directly instead)

```bash
dotnet new mqd-mod \
  --name            CoolMod \
  --guid            com.yourname.coolmod \
  --modAuthor       "Your Name" \
  --modDescription  "Adds cool items to MQD." \
  --tsNamespace     YourThunderstoreUsername
```

| Parameter | Default | Replaces in files |
|---|---|---|
| `--name` | _(required)_ | `MyMod` everywhere (files, namespaces, class names) |
| `--guid` | `com.author.mymod` | `com.author.mymod` in `Plugin.cs` |
| `--modAuthor` | `YourName` | `"YourName"` in `Plugin.cs` |
| `--modDescription` | `A short description of your mod.` | description string in `Plugin.cs` and `thunderstore.toml` |
| `--tsNamespace` | `YourNamespace` | `YourNamespace` in `thunderstore.toml` |

---

## Prerequisites

| Tool | Minimum version | Download |
|---|---|---|
| .NET SDK | 8 | https://dotnet.microsoft.com/download |
| BepInEx | 5 | https://github.com/BepInEx/BepInEx/releases |
| MQDAPI.Core.dll | 0.1.0 | https://github.com/YOUR_ORG/MQDAPI/releases |

---

## After scaffolding

### 1. Place MQDAPI.Core.dll in libs/

1. Download `MQDAPI.Core.dll` from the [MQDAPI releases page](https://github.com/YOUR_ORG/MQDAPI/releases).
2. Place it here:

```
CoolMod/
└── libs/
    └── MQDAPI.Core.dll    ← here
```

The `libs/` folder exists in the scaffolded project (kept by `.gitkeep`) but `*.dll`
files are gitignored, so this DLL will never be committed.

### 2. Review remaining placeholders

Even with all parameters set, a few items need manual attention:

| Item | File | Action |
|---|---|---|
| `TODO_game_community` | `thunderstore.toml` | Replace with the MQD Thunderstore community slug |
| `YOURNAME/CoolMod` | `README.md` | Replace with your actual GitHub repo URL |
| `YOUR_ORG/MQDAPI` | `README.md` | Replace with the MQDAPI GitHub org/repo |
| `icon.png` | project root | Replace with your real 256×256 PNG mod icon |

---

## Building

```bash
# Debug build (local testing)
dotnet build CoolMod.sln

# Release build (required before Thunderstore packaging)
dotnet build CoolMod.sln -c Release
```

| Configuration | Output path |
|---|---|
| Debug | `CoolMod/bin/Debug/netstandard2.1/CoolMod.dll` |
| Release | `CoolMod/bin/Release/netstandard2.1/CoolMod.dll` |

---

## Installing into the game (manual)

Copy the built DLL to your game folder:

```
<game>/BepInEx/plugins/CoolMod/CoolMod.dll
```

Launch the game and check `BepInEx/LogOutput.log` for:

```
[Info   :   CoolMod] CoolMod v1.0.0 ready.
```

---

## Auto-deploy on build (optional)

`CoolMod.csproj` includes a `DeployToBepInEx` MSBuild target that copies the DLL to
the game folder automatically after every build. Enable it by setting `GameDir`.

**Option A — one-off:**

```bash
dotnet build -p:GameDir="C:\Program Files (x86)\Steam\steamapps\common\MQD"
```

**Option B — permanent, per-machine (gitignored):**

Create `CoolMod/CoolMod.csproj.user` (`.user` files are gitignored):

```xml
<?xml version="1.0" encoding="utf-8"?>
<Project>
  <PropertyGroup>
    <GameDir>C:\Program Files (x86)\Steam\steamapps\common\MQD</GameDir>
  </PropertyGroup>
</Project>
```

---

## Publishing to Thunderstore

1. Replace `icon.png` at the project root with a **256×256 PNG**.
2. Update `CoolMod/thunderstore.toml` — set `communities`, `websiteUrl`, and version.
3. Build in Release mode: `dotnet build CoolMod.sln -c Release`
4. Install the [Thunderstore CLI](https://github.com/thunderstore-io/thunderstore-cli)
   and run:
   ```bash
   tcli build   --config-path CoolMod/thunderstore.toml
   tcli publish --config-path CoolMod/thunderstore.toml
   ```

---

## How MQDAPI integration works

`Plugin.cs` performs three steps in `Awake()`:

**1. Version guard**

```csharp
if (!MQDAPICore.SupportsVersion("0.1.0")) { ... return; }
```

Checks the installed `MQDAPI.Core.dll` satisfies the major/minor requirement. Exits
`Awake()` gracefully if not — no BepInEx crash.

**2. Registration**

```csharp
ModRegistry.Register(new MQDModInfo(Guid, Name, Version, Author, Description));
```

Adds your mod to the central MQDAPI registry. Any in-game UI hooked via
`IModUIProvider` displays it automatically.

**3. Load ordering**

```csharp
[BepInDependency(MQDAPIPlugin.PluginGUID, BepInDependency.DependencyFlags.HardDependency)]
```

BepInEx loads `MQDAPI.Core` before your plugin, so the registry is ready in `Awake()`.

---

## Template structure

```
MQD-template/
├── .gitignore
├── .template.config/
│   └── template.json       — dotnet new template metadata and parameter definitions
├── README.md               — this file
├── icon.png                — 256×256 grey placeholder (replace before publishing)
├── nuget.config            — adds the BepInEx NuGet feed
├── MyMod.sln               — renamed to <Name>.sln by dotnet new
├── libs/
│   └── .gitkeep            — empty; place MQDAPI.Core.dll here to build
└── MyMod/                  — renamed to <Name>/ by dotnet new
    ├── MyMod.csproj        — framework settings, DLL ref, deploy target
    ├── Plugin.cs           — BepInEx entry point with full MQDAPI integration
    ├── Polyfills.cs        — IsExternalInit shim (required for records on netstandard2.1)
    ├── Patches/
    │   └── ExamplePatch.cs — Harmony prefix/postfix example (replace with real game targets)
    ├── README.md           — Thunderstore listing README
    └── thunderstore.toml   — Thunderstore publish configuration
```

---

## License

MIT
