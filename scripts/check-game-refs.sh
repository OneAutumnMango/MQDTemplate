#!/usr/bin/env bash
# Usage: check-game-refs.sh <scaffold-dir> <Name>
# Checks the GameDir handling of a mod scaffolded from this template: builds <Name>.sln in Release three times
# (no GameDir; GameDir with no *_Data/Managed; GameDir with two *_Data/Managed) and asserts the build output.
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

# (d) ManagedDir set explicitly without a trailing slash: its DLLs become LocalReferences and the Unity stubs are dropped.
mkdir -p "$tmp/managed"
: > "$tmp/managed/stub.dll"
csproj="$dir/$name/$name.csproj"
out="$(dotnet msbuild "$csproj" "-p:ManagedDir=$(winpath "$tmp/managed")" -getItem:LocalReferences -getItem:PackageReference 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(d) msbuild evaluation with ManagedDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'stub.dll' <<<"$out" || fail "(d) ManagedDir without trailing slash did not yield stub.dll in LocalReferences"
if grep -qF 'UnityEngine.Modules' <<<"$out"; then fail "(d) UnityEngine.Modules stubs still referenced with ManagedDir set"; fi

# (e) ManagedDir set to a folder that does not exist: warning, stubs used, build still succeeds.
out="$(dotnet build "$sln" -c Release "-p:ManagedDir=$(winpath "$tmp/nope")" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] || { fail "(e) build with missing ManagedDir exited $rc"; echo "$out" | tail -20; }
grep -qF 'ManagedDir is set but the folder does not exist' <<<"$out"   || fail "(e) missing warning 'ManagedDir is set but the folder does not exist'"

if [ "$failed" -ne 0 ]; then exit 1; fi
echo "OK"
