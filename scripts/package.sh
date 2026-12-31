#!/usr/bin/env bash
# Builds the release zip and release.json for BFF <version>, uploads the zip to
# CurseForge (when CF_API_KEY and CURSEFORGE_PROJECT_ID are set) and uploads
# both to the GitHub release bff@<version>. Bumpy runs this as the package's
# publishCommand, after it has created that release as a draft and before it
# finalises it.
#
#   scripts/package.sh 0.1.0              build and upload
#   scripts/package.sh 0.1.0 --no-upload  build only, into .release/
#
# A prerelease version (2.17.0-beta-a1b2c3d, from bumpy's snapshot in
# .github/workflows/beta.yml) is a beta: CurseForge only, as a beta file, with
# the pending bump files at the top of its changelog. Bumpy makes no GitHub
# release for a snapshot, so there's none to upload to.
#
# Needs bash 4+ (the packager's), git, curl, jq, node and svn (CurseForge
# externals); gh for the upload. On macOS, run it in a Linux container.
set -euo pipefail

PACKAGER_VERSION="v2.6.1"

usage() {
  echo "usage: scripts/package.sh <version> [--no-upload]" >&2
  exit 2
}

version="${1:-}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || usage
upload=true
case "${2:-}" in
  "") ;;
  --no-upload) upload=false ;;
  *) usage ;;
esac

# A release uploads to CurseForge when it can and always to its GitHub release;
# a beta must reach CurseForge, and has no GitHub release.
beta=false
[[ "$version" == *-* ]] && beta=true
curseforge=false
[[ -n "${CF_API_KEY:-}" && -n "${CURSEFORGE_PROJECT_ID:-}" ]] && curseforge=true
github=false
if $upload && ! $beta; then github=true; fi
if $upload && ! $curseforge; then
  if $beta; then
    echo "A beta only goes to CurseForge, and CF_API_KEY or CURSEFORGE_PROJECT_ID isn't set" >&2
    exit 1
  fi
  echo "CF_API_KEY or CURSEFORGE_PROJECT_ID not set; skipping CurseForge" >&2
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

tag="v$version"
release_dir="$root/.release"
zip="BFF-$tag.zip"

# The packager takes the version from a tag on HEAD. Bumpy's tag (bff@X.Y.Z)
# would put "bff@0.1.0" in the .toc, so tag v<version> for the build only. It's
# never pushed. On a retry bumpy's lightweight tag can sit on HEAD too; the
# packager prefers the highest name, so v<version> still wins.
work="$(mktemp -d)"
# CHANGELOG.md is rewritten below, so it needs a clean one to put back.
git diff --quiet HEAD -- CHANGELOG.md || { echo "CHANGELOG.md has uncommitted changes, which a build would lose" >&2; exit 1; }
trap 'git tag -d "$tag" >/dev/null 2>&1 || true; git checkout -- ChangelogText.lua CHANGELOG.md 2>/dev/null || true; rm -rf "$work"' EXIT
git tag -f "$tag" >/dev/null

# What's new reads the newest releases from ChangelogText.lua, which the
# checkout carries empty: write them in for the zip. The packager copies the
# working tree, so the zip gets this copy; the trap puts the empty one back.
scripts/changelog-text.sh

# A beta's CHANGELOG.md (CurseForge's changelog, through .pkgmeta) starts with
# what it brings. After changelog-text.sh, so What's new never lists a beta;
# it's off on a beta anyway, since Changelog.version only takes X.Y.Z.
if $beta; then
  { head -n 1 CHANGELOG.md; echo; scripts/pending-changelog.sh "$version"; echo; tail -n +2 CHANGELOG.md; } >"$work/CHANGELOG.md"
  cp "$work/CHANGELOG.md" CHANGELOG.md
fi

# CurseForge renders bumpy's format badly, so the zip and CurseForge get a
# rewritten one. Last, since changelog-text.sh reads bumpy's.
node scripts/curseforge-changelog.mjs <CHANGELOG.md >"$work/curseforge.md"
cp "$work/curseforge.md" CHANGELOG.md

# The packager fetches the .pkgmeta externals, leaves out the ignored paths and
# writes .release/BFF-v<version>.zip. Bumpy owns the GitHub release, so the
# packager only ever uploads to CurseForge: with -p and CF_API_KEY it uploads
# the zip there (game versions from the .toc's interfaces, changelog from
# .pkgmeta's manual-changelog); otherwise it builds only (-d). The other hosts'
# tokens are unset so it never uploads anywhere else.
# Run it as if outside Actions: on a branch push it skips building when HEAD has
# a tag ("Found future tag"), expecting a tag build to follow, and our build tag
# is on HEAD. Outside Actions it only loses its log groups and step outputs.
packager_args=(-r "$release_dir")
if $upload && $curseforge; then
  packager_args+=(-p "$CURSEFORGE_PROJECT_ID")
else
  packager_args+=(-d)
fi
curl -fsSL -o "$work/release.sh" \
  "https://raw.githubusercontent.com/BigWigsMods/packager/$PACKAGER_VERSION/release.sh"
env -u GITHUB_ACTIONS -u GITHUB_OAUTH -u GITHUB_API_TOKEN -u WOWI_API_TOKEN -u WAGO_API_TOKEN \
  bash "$work/release.sh" "${packager_args[@]}"
[[ -f "$release_dir/$zip" ]] || { echo "The packager didn't write $zip" >&2; exit 1; }

# The packager only writes release.json (read by WowUp) in its GitHub upload
# step, which never runs here, so write it here in the same format: one entry
# for the zip, one metadata row per interface in the .toc, with the packager's
# flavour names. BFF only ships for Forever and retail.
interface_flavor() {
  case "$1" in
    16???) echo forever ;;
    1[0-9][0-9][0-9][0-9][0-9]) echo mainline ;;
    *) echo "No flavour for interface $1 in BFF.toc" >&2; exit 1 ;;
  esac
}
metadata="[]"
for interface in $(sed -n 's/^## Interface:[[:space:]]*//p' BFF.toc | tr -d '\r' | tr ',' ' '); do
  flavor="$(interface_flavor "$interface")"
  metadata="$(jq -c --arg flavor "$flavor" --argjson interface "$interface" \
    '. + [{flavor: $flavor, interface: $interface}]' <<<"$metadata")"
done
[[ "$metadata" != "[]" ]] || { echo "No ## Interface: line in BFF.toc" >&2; exit 1; }
jq -n --arg version "$tag" --arg filename "$zip" --argjson metadata "$metadata" \
  '{releases: [{name: "BFF", version: $version, filename: $filename, nolib: false, metadata: $metadata}]}' \
  >"$release_dir/release.json"

if $github; then
  # gh finds a draft release by its pending tag name too.
  gh release upload "bff@$version" "$release_dir/$zip" "$release_dir/release.json" --clobber
else
  echo "Built $release_dir/$zip and $release_dir/release.json"
fi
