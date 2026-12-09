#!/usr/bin/env bash
# Usage: plugin-version.sh
# Prints the PluginVersion value from AllFlagsTest/Plugin.cs (for example 1.0.0) to stdout.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
plugin="$root/AllFlagsTest/Plugin.cs"

if [ ! -f "$plugin" ]; then
  echo "Missing $plugin" >&2
  exit 1
fi

version="$(sed -n 's/.*const string PluginVersion = "\([^"]*\)".*/\1/p' "$plugin" | head -n 1 | tr -d '\r')"
if [ -z "$version" ]; then
  echo "Could not find 'const string PluginVersion = \"...\"' in AllFlagsTest/Plugin.cs" >&2
  exit 1
fi
echo "$version"
