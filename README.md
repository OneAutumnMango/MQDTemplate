# MQDFramework Mod Template

A `dotnet new` template for hot-reloadable [BepInEx 5](https://github.com/BepInEx/BepInEx) mods built on
[MQDFramework](https://github.com/OneAutumnMango/MQDFramework) (docs: <https://oneautumnmango.github.io/MQDFramework/>).

## What you get

A scaffolded mod derives from `ReloadableMod`, registers an overlay entry, loads one example Harmony module and can
check the game build. It compiles with no game files: the framework comes from NuGet. It also
comes with a GitHub Actions setup that builds the mod on every push and pull request and, when you push a version
tag, publishes a ready-to-upload zip as a GitHub release.

## Install the template

Needs the [.NET SDK](https://dotnet.microsoft.com/download) (9.0 or later). Install once, from NuGet:

```powershell
dotnet new install MQDModding.MQDTemplate
```

Without access to nuget.org, install it from a clone instead, see [Install from a clone](https://oneautumnmango.github.io/MQDFramework/how-to/install-the-template-from-nuget.html#install-from-a-clone).

## Create a mod

```powershell
dotnet new mqd-mod --name CoolMod --guid com.yourname.coolmod --modDescription "Adds cool things to the game."
```

## Build it

```powershell
cd CoolMod
dotnet build CoolMod.sln -c Release
```

## Documentation

- [Make a mod from the template](https://oneautumnmango.github.io/MQDFramework/tutorials/mod-from-template.html): the guided walk-through (start here).
- [Install the template from NuGet](https://oneautumnmango.github.io/MQDFramework/how-to/install-the-template-from-nuget.html): versions, update, uninstall, clone fallback, short-name clash.
- [Mod template reference](https://oneautumnmango.github.io/MQDFramework/reference/mod-template.html): scaffold parameters, deploy folders, the real game, the framework package, CI and the framework version.
- [Install BepInEx and the framework](https://oneautumnmango.github.io/MQDFramework/how-to/install-framework.html)
- [Set up hot reload](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-hot-reload.html)
- [Set up CI for your mod](https://oneautumnmango.github.io/MQDFramework/how-to/set-up-ci-for-your-mod.html)

## Contributing and releasing

Template structure and tests: see
[CONTRIBUTING.md](https://github.com/OneAutumnMango/MQDTemplate/blob/main/CONTRIBUTING.md).
How the template is released to NuGet: see
[Release the template](https://oneautumnmango.github.io/MQDFramework/how-to/release-the-template.html).

## License

MIT
