#!/usr/bin/env bash
# Usage: check-package.sh <zip> <Name>
# Fails (exit 1) when the zip holds anything other than
#   BepInEx/plugins/<Name>/<Name>.dll and BepInEx/plugins/<Name>/LICENSE
# (directory entries are allowed), or when BepInEx/plugins/<Name>/<Name>.dll is missing. Keeps game DLLs and other stray files out of the release.
set -euo pipefail

zip="${1:?usage: check-package.sh <zip> <Name>}"
name="${2:?usage: check-package.sh <zip> <Name>}"

if [ ! -f "$zip" ]; then
  echo "Missing package: $zip" >&2
  exit 1
fi

if command -v python3 >/dev/null 2>&1; then
  py=python3
elif command -v python >/dev/null 2>&1; then
  py=python
else
  echo "python3 or python is required to inspect the zip" >&2
  exit 1
fi

# Address the zip relatively: on Windows, Git Bash and an MSYS2 python can disagree about absolute paths.
cd "$(dirname "$zip")"
file="$(basename "$zip")"

# Names are read with zipfile.namelist() rather than parsing 'python -m zipfile -l' columns, so entry names
# containing spaces cannot be mangled.
entries="$("$py" -c 'import sys, zipfile; print("\n".join(zipfile.ZipFile(sys.argv[1]).namelist()))' "$file")"

bad=0
found=0
while IFS= read -r entry; do
  entry="${entry%$'\r'}"
  case "$entry" in
    "") ;;
    */) ;;
    "BepInEx/plugins/$name/$name.dll") found=1 ;;
    "BepInEx/plugins/$name/LICENSE") ;;
    *)
      echo "Unexpected file in package: $entry" >&2
      bad=1
      ;;
  esac
done <<< "$entries"

if [ "$found" -ne 1 ]; then
  echo "Missing file in package: BepInEx/plugins/$name/$name.dll" >&2
  bad=1
fi

exit "$bad"
