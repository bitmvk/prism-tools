#!/usr/bin/env bash
set -euo pipefail
python3 -I -c 'import tomllib' 2>/dev/null || { echo "$(basename "$0") needs python3 3.11 or newer (it reads tool.toml with tomllib)" >&2; exit 1; }

usage() {
  cat <<'USAGE'
usage: ./release.sh [--upload]
Fails if the code has a comment. Then packs every tool under tools/ into <id>.zip and writes
tools.json to dist/v<VERSION>/. With --upload, creates the GitHub release v<VERSION> if needed
and uploads them.

A tool whose zip is the same as in the previous release keeps that release's rev, `released` and
oldest app. A changed or new tool takes the next rev, this VERSION, and needs the app version
named in OLDEST_APP. Needs python3 and gh (signed in).
USAGE
}

UPLOAD=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --upload) UPLOAD=1 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
python3 -I scripts/deny_comments.py
python3 -B -m unittest discover -s scripts

VERSION="$(tr -d '[:space:]' < VERSION)"
OLDEST_APP="$(tr -d '[:space:]' < OLDEST_APP)"
TAG="v$VERSION"
REPO="bitmvk/prism-tools"
OUT="$ROOT/dist/$TAG"
rm -rf "$OUT"; mkdir -p "$OUT"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

RELEASES="$(gh release list --repo "$REPO" --limit 30 --json tagName --jq '.[].tagName')"
PREV_TAG="$(printf '%s\n' "$RELEASES" | grep -vxF "$TAG" | head -n 1 || true)"
PREVIOUS_INDEX=()
if [ -n "$PREV_TAG" ]; then
  gh release download "$PREV_TAG" --repo "$REPO" --pattern tools.json --dir "$WORK"
  PREVIOUS_INDEX=(--previous-index "$WORK/tools.json")
  echo "previous release: $PREV_TAG"
fi

python3 -I scripts/pack.py --out "$OUT" --repo "$REPO" --version "$VERSION" --oldest-app "$OLDEST_APP" "${PREVIOUS_INDEX[@]}"

if [ "$UPLOAD" = 1 ]; then
  gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1 || gh release create "$TAG" --repo "$REPO" --title "$TAG" --notes "Tools for Prism."
  gh release upload "$TAG" "$OUT"/*.zip "$OUT/tools.json" --repo "$REPO" --clobber
  echo "uploaded to $REPO@$TAG"
else
  echo "written to $OUT (pass --upload to publish)"
fi
