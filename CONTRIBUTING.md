# Contributing to the MQDFramework Mod Template

This file is for the maintainers and contributors of this repository: how the template is released to NuGet, how the repository is laid out and how to test a change. To use the template, see the [README](README.md) and the [Mod template reference](https://oneautumnmango.github.io/MQDFramework/reference/mod-template.html).

## Releasing the template

This section is for the maintainers of this repository. The template is published to nuget.org as the package
`MQDModding.MQDTemplate` (package type Template). Its version is the git tag (MinVer), independent of the framework
version. Version 0.1.0 was published on 2026-12-10, and the commands in [the README](README.md#install-the-template)
install it. Each later release is a new tag chosen at release time.

**First run on GitHub (2026-12-10).** The workflows were written and rehearsed locally on Windows. Their first run on
GitHub, in pull request 1 (`build`, `snapshots` and `scaffold` on Ubuntu and Windows, and `package`), found two
Linux-only defects, both fixed in commit 72d2c08 before the release: a `/tmp` path in a scaffold comment that the
snapshot verifier scrubs on Linux, and a backslash in the `PackagePath` of the pack project that produced a package
with missing content on Linux. The tag `0.1.0` then ran `publish.yml` (run 48449505842): `test`, `pack` and `push`
succeeded and `MQDModding.MQDTemplate 0.1.0` was pushed. The scaffold's own `Release` workflow failed at its tag check
on that tag, as described below; it pushed nothing. Lesson: run a new workflow on GitHub (a pull request) on Linux and
Windows before tagging. Not yet verified: the scaffold's `release.yml` publishing a GitHub release for a real mod tag.
The README packed into 0.1.0 still says the package is not published yet; the next release carries the updated README.

**Release steps.** Release the framework first, then:

1. Bump the framework pin to the new framework version, in the same three places as in
   [Update the framework version](https://oneautumnmango.github.io/MQDFramework/reference/mod-template.html#update-the-framework-version), but in this repository: `MQDFrameworkVersion` in
   `MyMod/MyMod.csproj`, the `[BepInDependency]` version in `MyMod/Plugin.cs` and the requirement line in
   `MyMod/README.md`. Update the snapshots under `tests/Template.Tests/Snapshots` (see
   [Contribute to this template](#contribute-to-this-template)) and run `dotnet test tests/Template.Tests -c Release`.
2. Commit and push to `main`.
3. Tag the commit with the package version, exactly `X.Y.Z` with no `v` prefix, and push the tag:

   ```powershell
   git tag <X.Y.Z>
   git push origin <X.Y.Z>
   ```

   MinVer uses the tag as the package version. A tag such as `1.0.0-rc1` would publish as a prerelease. A tag that is
   not a version (`X.Y.Z`, optionally with a prerelease suffix such as `-rc1`) fails the version check before anything
   is pushed.

   **The scaffold's `Release` workflow also starts on this tag.** This repository's root is also the scaffold, so the
   `release.yml` that every scaffolded mod gets lives here too and triggers on the same `?*.?*.?*` tags as
   `publish.yml`. Its tag check compares the tag with `PluginVersion` in `MyMod/Plugin.cs`, so a template tag makes the
   `Release` run fail at that check. This is expected: ignore the red `Release` run. Never tag the template with the
   scaffold's current `PluginVersion`: the check would then pass and that workflow would create a GitHub release with a
   `MyMod-<version>-BepInEx.zip` attached. The failed run is harmless: it pushes nothing, and the package is published
   only by `publish.yml`.

**What `publish.yml` does.** It runs on a pushed tag matching `?*.?*.?*`, and on manual runs (`workflow_dispatch`).

- Job `test` calls `template-test.yml`: the snapshot tests, the scaffold checks and the package check (its `package`
  job uploads the artifact `template-package-ci`).
- Job `pack` packs `pack/MQDModding.MQDTemplate.csproj`, runs `scripts/check-template-package.sh <nupkg> [<expected-version>]`
  (on a tag it also checks that the package version equals the tag), uploads the package as the artifact
  `template-package` and decides whether to push. It has `contents: read` only.
- Job `push` runs only for a tag, when `NUGET_USER` is set, and runs in the `nuget` environment. It downloads the
  `template-package` artifact, logs in with `NuGet/login@v1` (trusted publishing, an OIDC token exchanged for a
  one-hour temporary key) and runs `dotnet nuget push --skip-duplicate`. It checks out no code and runs no repository
  script. It is the only job with `id-token: write`.
- A manual run tests, packs and checks only and never pushes. If `NUGET_USER` is not set, a tag run still tests, packs
  and checks, prints a warning and does not push.
- If only the `push` job fails, re-run that job: `--skip-duplicate` makes a re-run safe.

**One-time setup for the first push.** There is no API key to create or store: the login action returns a temporary key
for each run (the push step reads it from the login step's output, named `NUGET_API_KEY`).

1. On nuget.org, add a trusted publishing policy for the package: owner `OneAutumnMango`, repository `MQDTemplate`,
   workflow file `publish.yml`, environment `nuget`. The policy belongs to a nuget.org account that owns, or will own,
   the package ID `MQDModding.MQDTemplate`.
2. Add the repository secret `NUGET_USER`: the nuget.org profile name that owns the policy (not the email address).
   It must be a repository secret, not a secret of the `nuget` environment. The `pack` job has no environment, so an
   environment-only secret looks unset to it and nothing is pushed (only a warning is printed).
3. Create the GitHub environment `nuget` (repository settings, Environments). GitHub creates an unprotected
   environment the first time a workflow names it, so create it first and protect it:
   - A deployment rule that limits the environment to tags matching `*.*.*` stops runs on a branch ref (a manual run,
     or a workflow edited on a branch) from using the environment and its OIDC login. It does not stop someone with
     write access from pushing a matching tag.
   - A required reviewer on the environment is what gates tag runs. It is recommended.

The framework repository uses the same setup with the repository `MQDFramework` and the workflow file `release.yml`;
see [Release a new version](https://oneautumnmango.github.io/MQDFramework/how-to/release.html). Installing the
published template is covered in
[Install the template from NuGet](https://oneautumnmango.github.io/MQDFramework/how-to/install-the-template-from-nuget.html).

To check the package locally, run in Git Bash from the root of this repository (it needs Python 3):

```bash
dotnet pack pack/MQDModding.MQDTemplate.csproj -c Release -o nupkg
bash scripts/check-template-package.sh nupkg/MQDModding.MQDTemplate.*.nupkg
```

The check scaffolds a mod from the package with `--debug:custom-hive`, so the template installed on your machine is not
touched.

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
