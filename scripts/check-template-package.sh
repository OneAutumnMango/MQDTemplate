#!/usr/bin/env bash
# Usage: check-template-package.sh <nupkg> [<expected-version>]   (run from the repo root)
# Checks the template package built from pack/MQDModding.MQDTemplate.csproj:
#   1. the nuspec has the expected id, package type, license, readme, authors, repository url (and version, if given);
#   2. no entry name contains a backslash (a Windows-style PackagePath breaks the package on Linux); nothing but
#      package metadata, LICENSE, README.md and content/** is packed; no repo-only file (a deny list in this script),
#      build output, .git entry or editor/OS leftover (.vs, .idea, .DS_Store, Thumbs.db, *.user, *~)
#      leaked into content/ and the files a scaffold needs are there. This does not read the globs in
#      .template.config/template.json (sources.exclude): drift between that list and the csproj Exclude list shows up
#      only through the deny list here and through step 3;
#   3. the package installs into a throw-away template hive, scaffolds, and the scaffold has the same file list as
#      the Default snapshot and passes scripts/check-template.sh (so a packed file that sources.exclude does not
#      exclude, and that is not in the snapshot, fails here).
# Every dotnet new call uses --debug:custom-hive, so the global template install is never touched.
# Prints one FAIL line per failed assertion and exits 1 at the end if any failed; prints OK and exits 0 otherwise.
set -uo pipefail

nupkg="${1:?usage: check-template-package.sh <nupkg> [<expected-version>]}"
expected_version="${2:-}"

if [ ! -f "$nupkg" ]; then
  echo "FAIL: package not found: $nupkg"
  exit 1
fi

if command -v python3 >/dev/null 2>&1; then
  py=python3
elif command -v python >/dev/null 2>&1; then
  py=python
else
  echo "FAIL: python3 or python is required to inspect the package"
  exit 1
fi

repo="$(pwd)"
snapshot="$repo/tests/Template.Tests/Snapshots/Snapshot.Default.verified/mqd-mod"
if [ ! -d "$snapshot" ] || [ ! -f "$repo/scripts/check-template.sh" ]; then
  echo "FAIL: run this from the template repository root (missing the Default snapshot or scripts/check-template.sh)"
  exit 1
fi

# Windows-style paths for dotnet and python (Git Bash and an MSYS2 python can disagree about absolute paths).
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }

failed=0
fail() { echo "FAIL: $*"; failed=1; }

nupkg="$(cd "$(dirname "$nupkg")" && pwd)/$(basename "$nupkg")"

# 1 and 2: package structure.
structure="$("$py" - "$(native "$nupkg")" "$expected_version" <<'PY'
import sys, zipfile, re
import xml.etree.ElementTree as ET

path, expected_version = sys.argv[1], sys.argv[2]
problems = []
def fail(msg):
    problems.append(msg)

try:
    z = zipfile.ZipFile(path)
except Exception as e:
    print("FAIL: not a zip: %s" % e)
    sys.exit(0)

# A backslash in an entry name means the package was built with Windows-style paths in PackagePath metadata: on Linux
# NuGet then writes names like "content\MyMod\MyMod.csproj" and the template engine cannot read the package.
for n in z.namelist():
    if "\\" in n:
        fail("package entry name contains a backslash (use forward slashes in PackagePath): %s" % n)

names = [n for n in z.namelist() if not n.endswith("/")]

nuspecs = [n for n in names if "/" not in n and n.endswith(".nuspec")]
if len(nuspecs) != 1:
    fail("expected exactly one root .nuspec, found %d" % len(nuspecs))
else:
    root = ET.fromstring(z.read(nuspecs[0]))
    def strip(tag): return tag.split("}")[-1]
    meta = next((c for c in root if strip(c.tag) == "metadata"), None)
    def find(tag):
        return next((c for c in meta if strip(c.tag) == tag), None) if meta is not None else None
    def text(tag):
        e = find(tag)
        return (e.text or "").strip() if e is not None else None
    if meta is None:
        fail("nuspec has no metadata element")
    else:
        if text("id") != "MQDModding.MQDTemplate":
            fail("nuspec id is %r, expected MQDModding.MQDTemplate" % text("id"))
        pt = find("packageTypes")
        types = [c.get("name") for c in pt] if pt is not None else []
        if "Template" not in types:
            fail("nuspec packageType Template missing (found %r)" % types)
        lic = find("license")
        lic_ok = lic is not None and (
            (lic.get("type") == "file" and (lic.text or "").strip() == "LICENSE")
            or (lic.get("type") == "expression" and (lic.text or "").strip() == "MIT"))
        if not lic_ok:
            fail("nuspec license must be <license type=\"file\">LICENSE or type=\"expression\">MIT")
        if text("readme") != "README.md":
            fail("nuspec readme is %r, expected README.md" % text("readme"))
        if text("authors") != "OneAutumnMango":
            fail("nuspec authors is %r, expected OneAutumnMango" % text("authors"))
        repo = find("repository")
        if repo is None or repo.get("url") != "https://github.com/OneAutumnMango/MQDTemplate":
            fail("nuspec repository url is %r, expected https://github.com/OneAutumnMango/MQDTemplate"
                 % (repo.get("url") if repo is not None else None))
        if expected_version and text("version") != expected_version:
            fail("nuspec version is %r, expected %s" % (text("version"), expected_version))

forbidden_prefixes = ["tests/", ".superpowers/", "pack/", "libs/", "dist/", "nupkg/", ".git/"]
forbidden_dirs = [".git", ".vs", ".idea"]
forbidden_names = [".git", ".DS_Store", "Thumbs.db"]
forbidden_files = [
    "scripts/check-template.sh", "scripts/check-game-refs.sh", "scripts/check-template-package.sh",
    ".github/workflows/template-test.yml", ".github/workflows/publish.yml",
    "LICENSE", "README.md", "CONTRIBUTING.md", "Config.Build.user.props",
]
required = [
    "content/.template.config/template.json", "content/MyMod/MyMod.csproj",
    "content/.github/workflows/ci.yml", "content/.github/workflows/release.yml",
    "content/scripts/package.sh", "content/scripts/check-package.sh",
]

for n in names:
    if n in ("LICENSE", "README.md", "[Content_Types].xml", "_rels/.rels") or n in nuspecs:
        continue
    if n.startswith("package/services/metadata/core-properties/"):
        continue
    if not n.startswith("content/"):
        fail("unexpected package entry outside content/: %s" % n)
        continue
    rel = n[len("content/"):]
    if any(rel.startswith(p) for p in forbidden_prefixes):
        fail("repo-only path packed into content/: %s" % rel)
    if rel in forbidden_files:
        fail("repo-only file packed into content/: %s" % rel)
    parts = rel.split("/")
    if parts[-1] in forbidden_names or any(p in forbidden_dirs for p in parts[:-1]):
        fail("repo or editor/OS leftover packed into content/: %s" % rel)
    if parts[-1].endswith(".user") or parts[-1].endswith("~"):
        fail("per-user or backup file packed into content/: %s" % rel)
    if "bin" in parts[:-1] or "obj" in parts[:-1]:
        fail("build output packed into content/: %s" % rel)
    if rel.endswith(".nupkg"):
        fail("a .nupkg is packed into content/: %s" % rel)

for r in required:
    if r not in names:
        fail("missing from package: %s" % r)
for r in ("LICENSE", "README.md"):
    if r not in names:
        fail("missing from package: %s" % r)

for p in problems:
    print("FAIL: " + p)
PY
)"
if [ -n "$structure" ]; then
  failed=1
  printf '%s\n' "$structure" | tr -d '\r'
fi

# 3: install into a throw-away hive, scaffold, compare with the Default snapshot, run check-template.sh.
tmp="$(mktemp -d)" || tmp=""
if [ -z "$tmp" ] || [ ! -d "$tmp" ] || [ "$tmp" = "/" ]; then
  fail "could not create a temporary directory (mktemp -d gave '$tmp')"
  exit 1
fi
trap 'rm -rf "$tmp"' EXIT
hive="$(native "$tmp/hive")"
scaf="$tmp/scaf"
scaf_native="$(native "$scaf")"
# Never let dotnet new scaffold into / or a relative path: both must be non-empty absolute paths under the temp dir.
case "$hive" in
  ?*/hive) ;;
  *) fail "bad hive path '$hive'"; exit 1 ;;
esac
case "$scaf_native" in
  /?*/scaf | [A-Za-z]:/?*/scaf) ;;
  *) fail "bad scaffold path '$scaf_native' (expected an absolute path ending in /scaf)"; exit 1 ;;
esac

if ! install_out="$(dotnet new install "$(native "$nupkg")" --debug:custom-hive "$hive" 2>&1)"; then
  fail "dotnet new install failed: $install_out"
elif ! scaffold_out="$(dotnet new mqd-mod --name PkgScaf --guid com.test.pkgscaf --modDescription "Pkg test." -o "$scaf_native" --debug:custom-hive "$hive" 2>&1)"; then
  fail "dotnet new mqd-mod failed: $scaffold_out"
else
  listing='import os, sys
root = sys.argv[1]
out = []
for d, _, files in os.walk(root):
    for f in files:
        out.append(os.path.relpath(os.path.join(d, f), root).replace(os.sep, "/"))
print("\n".join(sorted(out)))'
  actual="$("$py" -c "$listing" "$scaf_native" | tr -d '\r')"
  expected="$("$py" -c "$listing" "$(native "$snapshot")" | tr -d '\r' | sed 's/DefaultTest/PkgScaf/g' | LC_ALL=C sort)"
  actual="$(printf '%s\n' "$actual" | LC_ALL=C sort)"
  if [ "$actual" != "$expected" ]; then
    fail "scaffold file list differs from the Default snapshot: $(diff <(printf '%s\n' "$expected") <(printf '%s\n' "$actual") | tr '\n' ' ')"
  fi
  if ! check_out="$(bash "$repo/scripts/check-template.sh" "$scaf" PkgScaf 2>&1)"; then
    fail "check-template.sh failed on the scaffold: $check_out"
  fi
fi

if [ "$failed" -eq 0 ]; then
  echo "OK: $(basename "$nupkg") has the expected metadata and contents, installs and scaffolds like the snapshot"
fi
exit "$failed"
