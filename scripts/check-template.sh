#!/usr/bin/env bash
# Usage: check-template.sh <scaffold-dir> <Name> <guid> <description>
# Checks a mod scaffolded from this template (dotnet new mqd-mod --name <Name> --guid <guid> --modDescription <description>).
# Prints one line per failed assertion and exits 1 at the end if any failed; exits 0 when all hold.
set -uo pipefail

dir="${1:?usage: check-template.sh <scaffold-dir> <Name> <guid> <description>}"
name="${2:?usage: check-template.sh <scaffold-dir> <Name> <guid> <description>}"
guid="${3:?usage: check-template.sh <scaffold-dir> <Name> <guid> <description>}"
description="${4:?usage: check-template.sh <scaffold-dir> <Name> <guid> <description>}"

failed=0
fail() { echo "FAIL: $*"; failed=1; }

if [ ! -d "$dir" ]; then
  echo "FAIL: scaffold directory not found: $dir"
  exit 1
fi
dir="$(cd "$dir" && pwd)"

# 1. No template placeholder survives the rename (build output and downloaded libs are skipped).
left="$(grep -rIlE 'MyMod|com\.author\.mymod' "$dir" --exclude-dir=bin --exclude-dir=obj --exclude-dir=libs --exclude-dir=dist --exclude-dir=.git || true)"
if [ -n "$left" ]; then
  fail "placeholder MyMod or com.author.mymod still present in:"
  echo "$left" | sed 's/^/  /'
fi

# 2. The --guid and --modDescription parameters were applied.
if ! grep -qF "\"$guid\"" "$dir/$name/Plugin.cs" 2>/dev/null; then
  fail "$name/Plugin.cs does not contain the GUID \"$guid\""
fi
if ! grep -qF "\"$description\"" "$dir/$name/Plugin.cs" 2>/dev/null; then
  fail "$name/Plugin.cs does not contain the description \"$description\""
fi

# 3. Workflow files: the generated ones exist, the template's own self-test does not leak.
[ -f "$dir/.github/workflows/ci.yml" ] || fail ".github/workflows/ci.yml is missing from the scaffold"
[ -f "$dir/.github/workflows/release.yml" ] || fail ".github/workflows/release.yml is missing from the scaffold"
[ ! -e "$dir/.github/workflows/template-test.yml" ] || fail ".github/workflows/template-test.yml leaked into the scaffold"

# 4. The framework version agrees in the csproj, Plugin.cs and the mod README.
csproj_v="$(sed -n 's|.*<MQDFrameworkVersion>\([^<]*\)</MQDFrameworkVersion>.*|\1|p' "$dir/$name/$name.csproj" 2>/dev/null | head -n 1 | tr -d '\r')"
plugin_v="$(sed -n 's|.*\[BepInDependency("com.mqdframework.core", *"\([^"]*\)").*|\1|p' "$dir/$name/Plugin.cs" 2>/dev/null | head -n 1 | tr -d '\r')"
readme_v="$(sed -n 's|.*MQDFramework.* \([0-9][0-9A-Za-z.+-]*\) or later.*|\1|p' "$dir/$name/README.md" 2>/dev/null | head -n 1 | tr -d '\r')"
[ -n "$csproj_v" ] || fail "no MQDFrameworkVersion found in $name/$name.csproj"
[ -n "$plugin_v" ] || fail "no [BepInDependency(\"com.mqdframework.core\", ...)] version found in $name/Plugin.cs"
[ -n "$readme_v" ] || fail "no 'MQDFramework ... x.y.z or later' line found in $name/README.md"
if [ -n "$csproj_v" ] && [ -n "$plugin_v" ] && [ -n "$readme_v" ]; then
  if [ "$csproj_v" != "$plugin_v" ] || [ "$csproj_v" != "$readme_v" ]; then
    fail "framework version mismatch: csproj=$csproj_v Plugin.cs=$plugin_v README.md=$readme_v"
  fi
fi

# 5. The tag check accepts the plugin version and rejects a v-prefixed tag.
if version="$(bash "$dir/scripts/plugin-version.sh" 2>&1)"; then
  bash "$dir/scripts/check-tag-version.sh" "$version" >/dev/null 2>&1 || fail "check-tag-version.sh rejected the plugin version '$version'"
  if bash "$dir/scripts/check-tag-version.sh" "v$version" >/dev/null 2>&1; then
    fail "check-tag-version.sh accepted 'v$version' (tags have no v prefix)"
  fi
else
  fail "plugin-version.sh failed: $version"
fi

if [ "$failed" -eq 0 ]; then
  echo "OK: scaffold in $dir passes all template checks"
fi
exit "$failed"
