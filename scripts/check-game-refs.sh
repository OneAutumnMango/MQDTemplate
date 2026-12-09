#!/usr/bin/env bash
# Usage: check-game-refs.sh <scaffold-dir> <Name>
# Checks the GameDir, ManagedDir and deploy-folder handling of a mod scaffolded from this template, against the
# build output and MSBuild evaluation of <Name>.sln / <Name>.csproj. Assertions:
#   (a) no GameDir: no GameDir warning, build succeeds
#   (b) GameDir with no *_Data folder: "GameDir is set" warning, build succeeds
#   (c) GameDir with two *_Data/Managed folders: ambiguity warning, build succeeds
#   (d) ManagedDir with a UnityEngine.dll and no trailing slash: its DLLs become LocalReferences, stubs are dropped
#   (e) ManagedDir that does not exist: warning, build succeeds
#   (f) ManagedDir that exists but holds no UnityEngine.dll: warning, stubs used, build succeeds
#   (g) ScriptsDeployDir and PluginsDeployDir both set: "load the mod twice" warning, build succeeds
#   (h) only one of the two deploy folders set: no such warning
#   (i) no ManagedDir and a stray UnityEngine.dll in the project folder: stubs still referenced, LocalReferences empty
# Prints one line per failed assertion and exits 1 at the end if any failed; exits 0 when all hold.
set -uo pipefail

dir="${1:?usage: check-game-refs.sh <scaffold-dir> <Name>}"
name="${2:?usage: check-game-refs.sh <scaffold-dir> <Name>}"

failed=0
fail() { echo "FAIL: $*"; failed=1; }

if [ ! -d "$dir" ]; then
  echo "FAIL: scaffold directory not found: $dir"
  exit 1
fi
dir="$(cd "$dir" && pwd)"
sln="$dir/$name.sln"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# dotnet.exe needs a Windows-style path under Git Bash; elsewhere the path is already usable.
winpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }

mkdir -p "$tmp/empty" "$tmp/two/A_Data/Managed" "$tmp/two/B_Data/Managed"

# (a) no GameDir: no GameDir warning at all.
out="$(dotnet build "$sln" -c Release 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(a) build without GameDir exited $rc"; echo "$out" | tail -20; }
if grep -qF 'GameDir is set' <<<"$out"; then fail "(a) 'GameDir is set' appeared without GameDir"; fi

# (b) GameDir with no *_Data folder: warning, stubs used, build still succeeds.
out="$(dotnet build "$sln" -c Release "-p:GameDir=$(winpath "$tmp/empty")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(b) build with empty GameDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'GameDir is set but no *_Data/Managed folder was found' <<<"$out" \
  || fail "(b) missing warning 'GameDir is set but no *_Data/Managed folder was found'"

# (c) GameDir with two *_Data/Managed folders: ambiguity warning, build still succeeds.
out="$(dotnet build "$sln" -c Release "-p:GameDir=$(winpath "$tmp/two")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(c) build with ambiguous GameDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'more than one *_Data/Managed folder' <<<"$out" \
  || fail "(c) missing warning 'more than one *_Data/Managed folder'"

# (d) ManagedDir set explicitly without a trailing slash (and holding UnityEngine.dll): its DLLs become LocalReferences and the Unity stubs are dropped.
mkdir -p "$tmp/managed"
: > "$tmp/managed/stub.dll"
: > "$tmp/managed/UnityEngine.dll"
csproj="$dir/$name/$name.csproj"
out="$(dotnet msbuild "$csproj" "-p:ManagedDir=$(winpath "$tmp/managed")" -getItem:LocalReferences -getItem:PackageReference 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(d) msbuild evaluation with ManagedDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'stub.dll' <<<"$out" || fail "(d) ManagedDir without trailing slash did not yield stub.dll in LocalReferences"
if grep -qF 'UnityEngine.Modules' <<<"$out"; then fail "(d) UnityEngine.Modules stubs still referenced with ManagedDir set"; fi

# (e) ManagedDir set to a folder that does not exist: warning, stubs used, build still succeeds.
out="$(dotnet build "$sln" -c Release "-p:ManagedDir=$(winpath "$tmp/nope")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(e) build with missing ManagedDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'ManagedDir is set but the folder does not exist' <<<"$out" || fail "(e) missing warning 'ManagedDir is set but the folder does not exist'"

# (f) ManagedDir that exists but has no UnityEngine.dll: warning, stubs used, build still succeeds.
mkdir -p "$tmp/nodll/Managed"
out="$(dotnet build "$sln" -c Release "-p:ManagedDir=$(winpath "$tmp/nodll/Managed")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(f) build with ManagedDir without UnityEngine.dll exited $rc"; echo "$out" | tail -20; }
grep -qF 'ManagedDir exists but contains no UnityEngine.dll; building against the UnityEngine.Modules stubs.' <<<"$out"   || fail "(f) missing warning 'ManagedDir exists but contains no UnityEngine.dll'"

# (g) both deploy folders set (temp folders only): the double-load warning appears, build still succeeds.
twice='Both ScriptsDeployDir and PluginsDeployDir are set; BepInEx will load the mod twice. Set only one.'
mkdir -p "$tmp/scripts" "$tmp/plugins"
out="$(dotnet build "$sln" -c Release "-p:ScriptsDeployDir=$(winpath "$tmp/scripts")" "-p:PluginsDeployDir=$(winpath "$tmp/plugins")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(g) build with both deploy folders exited $rc"; echo "$out" | tail -20; }
grep -qF "$twice" <<<"$out" || fail "(g) missing warning '$twice'"

# (h) only one deploy folder set: no double-load warning.
out="$(dotnet build "$sln" -c Release "-p:ScriptsDeployDir=$(winpath "$tmp/scripts")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(h) build with only ScriptsDeployDir exited $rc"; echo "$out" | tail -20; }
if grep -qF 'will load the mod twice' <<<"$out"; then fail "(h) double-load warning appeared with only ScriptsDeployDir set"; fi
out="$(dotnet build "$sln" -c Release "-p:PluginsDeployDir=$(winpath "$tmp/plugins")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(h) build with only PluginsDeployDir exited $rc"; echo "$out" | tail -20; }
if grep -qF 'will load the mod twice' <<<"$out"; then fail "(h) double-load warning appeared with only PluginsDeployDir set"; fi

# (i) an empty ManagedDir must not resolve 'UnityEngine.dll' against the project folder: a stray file there changes nothing.
stray="$dir/$name/UnityEngine.dll"
: > "$stray"
out="$(dotnet msbuild "$csproj" -getItem:LocalReferences -getItem:PackageReference 2>&1)"; rc=$?
rm -f "$stray"
[ "$rc" -eq 0 ] || { fail "(i) msbuild evaluation with a stray UnityEngine.dll exited $rc"; echo "$out" | tail -20; }
grep -qF 'UnityEngine.Modules' <<<"$out" || fail "(i) UnityEngine.Modules stubs dropped because of a UnityEngine.dll in the project folder"
if grep -qF 'UnityEngine.dll' <<<"$out"; then fail "(i) a UnityEngine.dll in the project folder became a LocalReference"; fi

if [ "$failed" -ne 0 ]; then exit 1; fi
echo "OK"
