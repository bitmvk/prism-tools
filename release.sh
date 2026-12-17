#!/usr/bin/env bash
set -euo pipefail
python3 -I -c 'import tomllib' 2>/dev/null || { echo "$(basename "$0") needs python3 3.11 or newer (it reads tool.toml with tomllib)" >&2; exit 1; }

usage() {
  cat <<'USAGE'
usage: ./release.sh [--upload]
Packs every tool under tools/ into <id>.zip and writes tools.json to dist/v<VERSION>/. With
--upload, creates the GitHub release v<VERSION> if needed and uploads them.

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
PREV_INDEX=""
if [ -n "$PREV_TAG" ]; then
  gh release download "$PREV_TAG" --repo "$REPO" --pattern tools.json --dir "$WORK"
  PREV_INDEX="$WORK/tools.json"
  echo "previous release: $PREV_TAG"
fi

python3 -I - "$ROOT/tools" "$OUT" "$REPO" "$VERSION" "$OLDEST_APP" "$PREV_INDEX" <<'PY'
import hashlib, json, re, sys, tomllib, urllib.parse, zipfile
from pathlib import Path

tools, out = Path(sys.argv[1]), Path(sys.argv[2])
repo, version, oldest_app, prev_index = sys.argv[3:7]
NAMESPACE = "bitmvk"
SHARED_MODULES_DIR = "shared"
APP_CORE_MODULES_DIR = "core"
INCLUDE = re.compile(r'^\s*#include\s+"?([^"\s]+)"?\s*$', re.M)
FIXED_TIME = (1980, 1, 1, 0, 0, 0)
REGULAR_FILE_MODE = 0o100644


def files_with_shared_modules(package):
    files = {p.relative_to(package).as_posix(): p for p in package.rglob("*") if p.is_file()}
    unread = [p for p in files.values() if p.suffix == ".wgsl"]
    while unread:
        wgsl = unread.pop()
        for include in INCLUDE.findall(wgsl.read_text()):
            first_dir = include.split("/")[0]
            if include in files or first_dir == APP_CORE_MODULES_DIR:
                continue
            if first_dir != SHARED_MODULES_DIR:
                sys.exit(f"{wgsl}: #include `{include}` is neither in the package nor a shared module")
            files[include] = tools / include
            unread.append(files[include])
    return files


def newer(a, b):
    return [int(n) for n in a.split(".")] > [int(n) for n in b.split(".")]


previous = {}
if prev_index:
    previous = {t["id"]: t for t in json.loads(Path(prev_index).read_text())["tools"]}
    last_released = max((t["released"] for t in previous.values()), key=lambda v: [int(n) for n in v.split(".")])
    if not newer(version, last_released):
        sys.exit(f"VERSION {version} must be above {last_released}, the last release that changed a tool")

entries = []
for manifest in sorted(tools.rglob("tool.toml")):
    tool = tomllib.loads(manifest.read_text())
    tool_id = tool["id"]
    if not tool_id.startswith(NAMESPACE + "."):
        sys.exit(f"{manifest}: `{tool_id}` is outside the `{NAMESPACE}` namespace")
    zip_path = out / f"{tool_id}.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_STORED) as z:
        for name, path in sorted(files_with_shared_modules(manifest.parent).items()):
            info = zipfile.ZipInfo(name, FIXED_TIME)
            info.external_attr = REGULAR_FILE_MODE << 16
            z.writestr(info, path.read_bytes())
    data = zip_path.read_bytes()
    sha256 = hashlib.sha256(data).hexdigest()
    old = previous.get(tool_id)
    unchanged = old is not None and old["sha256"] == sha256
    if unchanged:
        stated = {k: old[k] for k in ("rev", "released", "requires")}
    else:
        stated = {
            "rev": old["rev"] + 1 if old else 1,
            "released": version,
            "requires": {"package": tool["package"], "app": oldest_app},
        }
    entry = {
        "id": tool_id,
        **stated,
        "name": tool["name"],
        "zip": f"https://github.com/{repo}/releases/download/{urllib.parse.quote(f'v{version}', safe='')}/{tool_id}.zip",
        "sha256": sha256,
        "bytes": len(data),
    }
    if "category" in tool:
        entry["category"] = tool["category"]
    entries.append(entry)
    print(f"{tool_id}: rev {entry['rev']}{' (unchanged)' if unchanged else ''}, {len(data)} bytes")

index = {"format": 1, "name": "Prism Tools", "namespace": NAMESPACE, "tools": entries}
(out / "tools.json").write_text(json.dumps(index, indent=2) + "\n")
PY

if [ "$UPLOAD" = 1 ]; then
  gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1 || gh release create "$TAG" --repo "$REPO" --title "$TAG" --notes "Tools for Prism."
  gh release upload "$TAG" "$OUT"/*.zip "$OUT/tools.json" --repo "$REPO" --clobber
  echo "uploaded to $REPO@$TAG"
else
  echo "written to $OUT (pass --upload to publish)"
fi
