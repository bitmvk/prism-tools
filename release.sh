#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
usage: ./release.sh <tag> [--upload]
Packs every tool directory (one holding a tool.toml) into <id>.zip and writes tools.json to
dist/<tag>/. With --upload, creates the GitHub release <tag> if needed and uploads them, so
the repo works as a Prism tool source (add it in Prism as owner/repo).
USAGE
}

[ "$#" -ge 1 ] || { usage >&2; exit 2; }
TAG="$1"; shift
UPLOAD=0
[ "${1:-}" = "--upload" ] && UPLOAD=1

ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || echo bitmvk/prism-noise-reduction)"
OUT="$ROOT/dist/$TAG"
rm -rf "$OUT"; mkdir -p "$OUT"

python3 -I - "$ROOT" "$OUT" "$REPO" "$TAG" <<'PY'
import hashlib, json, os, sys, tomllib, urllib.parse, zipfile

root, out, repo, tag = sys.argv[1:5]
NAMESPACE = "bitmvk"
FIXED_TIME = (1980, 1, 1, 0, 0, 0)
REGULAR_FILE_MODE = 0o100644
entries = []
for d in sorted(os.listdir(root)):
    pkg = os.path.join(root, d)
    manifest = os.path.join(pkg, "tool.toml")
    if not os.path.isfile(manifest):
        continue
    with open(manifest, "rb") as f:
        m = tomllib.load(f)
    tid = m["id"]
    assert tid.startswith(NAMESPACE + "."), f"{tid} is outside the {NAMESPACE} namespace"
    zpath = os.path.join(out, f"{tid}.zip")
    with zipfile.ZipFile(zpath, "w", zipfile.ZIP_STORED) as z:
        for name in sorted(os.listdir(pkg)):
            info = zipfile.ZipInfo(name, FIXED_TIME)
            info.external_attr = REGULAR_FILE_MODE << 16
            with open(os.path.join(pkg, name), "rb") as f:
                z.writestr(info, f.read())
    data = open(zpath, "rb").read()
    entry = {
        "id": tid,
        "rev": m["version"],
        "released": tag.lstrip("v"),
        "name": m["name"],
        "zip": f"https://github.com/{repo}/releases/download/{urllib.parse.quote(tag, safe='')}/{tid}.zip",
        "sha256": hashlib.sha256(data).hexdigest(),
        "bytes": len(data),
        "requires": {"package": m["package"]},
    }
    if "category" in m:
        entry["category"] = m["category"]
    entries.append(entry)
    print(f"{tid}: rev {entry['rev']}, {len(data)} bytes")

index = {"format": 1, "name": "Noise Reduction", "namespace": NAMESPACE, "tools": entries}
with open(os.path.join(out, "tools.json"), "w") as f:
    json.dump(index, f, indent=2)
    f.write("\n")
PY

if [ "$UPLOAD" = 1 ]; then
  gh release view "$TAG" >/dev/null 2>&1 || gh release create "$TAG" --title "$TAG" --notes "Tools for Prism."
  gh release upload "$TAG" "$OUT"/*.zip "$OUT/tools.json" --clobber
  echo "uploaded to $REPO@$TAG"
else
  echo "written to $OUT (pass --upload to publish)"
fi
