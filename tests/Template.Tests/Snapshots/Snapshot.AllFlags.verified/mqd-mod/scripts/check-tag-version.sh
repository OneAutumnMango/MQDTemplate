#!/usr/bin/env bash
# Usage: check-tag-version.sh <tag>
# Exits 0 when <tag> equals the PluginVersion in AllFlagsTest/Plugin.cs; exits 1 otherwise.
set -euo pipefail

tag="${1:?usage: check-tag-version.sh <tag>}"
version="$(bash "$(dirname "${BASH_SOURCE[0]}")/plugin-version.sh")"

if [ "$tag" != "$version" ]; then
  echo "Tag '$tag' does not match PluginVersion '$version' in AllFlagsTest/Plugin.cs (tags are X.Y.Z, no v prefix)" >&2
  exit 1
fi
echo "Tag '$tag' matches PluginVersion."
