#!/bin/sh
# Publish a release: tag HEAD as vVERSION, push main and the tag, and create
# the GitHub release with the core and the BIOS, which runs
# .github/workflows/db.yml to update the Downloader database.
#
# usage: scripts/release.sh [-n] VERSION RBF BIOS NOTES [BIOS_REPO [ASSET...]]
#
#   VERSION    1.1 (the tag is v1.1)
#   RBF        the core, named P8_YYYYMMDD.rbf as it installs
#   BIOS       boot.rom, built by mister_p8's scripts/build-bios.sh from a
#              clean tree: its version must be VERSION.x and name its commit
#   NOTES      the release text (markdown, one line per paragraph: GitHub
#              keeps line breaks in a release body)
#   BIOS_REPO  optional: the mister_p8 checkout, to tag the BIOS's commit
#              there too and push that tag
#   ASSET      optional, after BIOS_REPO: more files for the release page
#              (p8c for desktops); the Downloader database takes only the
#              core and the BIOS (scripts/generate_db.py)
#   -n         check everything and say what would happen, change nothing
#
# Every check runs before anything is tagged or pushed.
set -eu

dry=
[ "${1-}" = -n ] && { dry=1; shift; }
[ $# -ge 4 ] || { sed -n '6,20s/^# \{0,1\}//p' "$0" >&2; exit 2; }
version=$1 rbf=$2 bios=$3 notes=$4 bios_repo=${5-}
shift 4; [ $# -gt 0 ] && shift
for a in "$@"; do [ -s "$a" ] || { echo "release: $a: no such file" >&2; exit 1; }; done
tag=v$version
title="P8 for MiSTer $version"
fail() { echo "release: $*" >&2; exit 1; }

case $version in
  [0-9]*.[0-9]*) ;;
  *) fail "version '$version' is not like 1.1" ;;
esac
case $(basename "$rbf") in
  P8_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9].rbf) ;;
  *) fail "$rbf: the core must be named P8_YYYYMMDD.rbf (Downloader installs it under that name)" ;;
esac
[ -s "$rbf" ] || fail "$rbf: no such file"
[ -s "$notes" ] || fail "$notes: no such file"
[ "$(basename "$bios")" = boot.rom ] || fail "$bios: the BIOS must be named boot.rom"

# The BIOS's version: "1.1.0 cf081ce 2026-11-30" (crates/p8-fw/build.rs)
[ "$(dd if="$bios" bs=1 skip=16 count=4 2>/dev/null)" = P8V1 ] ||
  fail "$bios: no version in its header (not a 1.1+ BIOS?)"
bios_version=$(dd if="$bios" bs=1 skip=20 count=28 2>/dev/null | tr -d '\000')
case $bios_version in
  "$version".*" "*) ;;
  *) fail "$bios: version '$bios_version' is not $version.x" ;;
esac
bios_commit=$(echo "$bios_version" | cut -d' ' -f2)
case $bios_commit in
  *+) fail "$bios: built from a tree with uncommitted changes ($bios_version)" ;;
  dev|'') fail "$bios: not built by build-bios.sh ($bios_version)" ;;
esac
if [ -n "$bios_repo" ]; then
  git -C "$bios_repo" cat-file -e "$bios_commit^{commit}" 2>/dev/null ||
    fail "$bios_repo: no commit $bios_commit (the BIOS's)"
  git -C "$bios_repo" ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null &&
    fail "$bios_repo: tag $tag is already on origin"
fi

[ "$(git branch --show-current)" = main ] || fail "not on main"
git diff --quiet HEAD || fail "uncommitted changes"
git fetch -q origin main
git merge-base --is-ancestor origin/main HEAD || fail "origin/main has commits that HEAD doesn't"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && fail "tag $tag already exists here"
git ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null && fail "tag $tag is already on origin"
gh release view "$tag" >/dev/null 2>&1 && fail "release $tag already exists"

cat <<EOF
release $tag  "$title"
  core   $(git rev-parse --short HEAD) $(git log -1 --format=%s HEAD)
         $rbf  $(md5sum <"$rbf" | cut -c1-32)
  BIOS   $bios_version
         $bios  $(md5sum <"$bios" | cut -c1-32)
  notes  $notes
EOF
for a in "$@"; do echo "  asset  $a  $(md5sum <"$a" | cut -c1-32)"; done
[ -n "$bios_repo" ] && echo "  also tags $tag at $bios_commit in $bios_repo"
[ -n "$dry" ] && { echo "(dry run: nothing done)"; exit 0; }

printf 'Publish? This is public and starts Update All for everyone [y/N] '
read -r answer
[ "$answer" = y ] || fail "not published"

if [ -n "$bios_repo" ]; then
  git -C "$bios_repo" tag -a "$tag" -m "$title (BIOS)" "$bios_commit"
  git -C "$bios_repo" push origin "refs/tags/$tag"
fi
git tag -a "$tag" -m "$title"
git push origin main "refs/tags/$tag"
gh release create "$tag" --verify-tag --title "$title" --notes-file "$notes" "$rbf" "$bios" "$@"
echo "the database workflow: gh run list -w database -L 1"
