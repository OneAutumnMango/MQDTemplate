#!/usr/bin/env bash
# Usage: package.sh <version> <outdir>
# Packages the Release build into <outdir>/AllFlagsTest-<version>-BepInEx.zip with the layout
# BepInEx/plugins/AllFlagsTest/AllFlagsTest.dll (plus LICENSE when the repository root has one).
set -euo pipefail

version="${1:?usage: package.sh <version> <outdir>}"
outdir="${2:?usage: package.sh <version> <outdir>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dll="$root/AllFlagsTest/bin/Release/net472/AllFlagsTest.dll"

if [ ! -f "$dll" ]; then
  echo "Missing build output: $dll (run 'dotnet build AllFlagsTest.sln -c Release' first)" >&2
  exit 1
fi

if command -v python3 >/dev/null 2>&1; then
  py=python3
elif command -v python >/dev/null 2>&1; then
  py=python
else
  echo "python3 or python is required to create the zip" >&2
  exit 1
fi

mkdir -p "$outdir"
outdir="$(cd "$outdir" && pwd)"
zip="$outdir/AllFlagsTest-$version-BepInEx.zip"
rm -f "$zip"

# The staging folder lives inside <outdir> and the zip is addressed relatively: on Windows, Git Bash and an MSYS2
# python can disagree about what the temp folder is, so no absolute temp path is ever handed to python.
stage="$outdir/.stage"
rm -rf "$stage"
trap 'rm -rf "$stage"' EXIT
plugin_dir="$stage/BepInEx/plugins/AllFlagsTest"
mkdir -p "$plugin_dir"
cp "$dll" "$plugin_dir/"
if [ -f "$root/LICENSE" ]; then
  cp "$root/LICENSE" "$plugin_dir/"
fi

(cd "$stage" && "$py" -m zipfile -c "../AllFlagsTest-$version-BepInEx.zip" BepInEx)
bash "$root/scripts/check-package.sh" "$zip" AllFlagsTest
echo "Packaged $zip"
