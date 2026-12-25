import argparse
import hashlib
import json
import re
import sys
import tomllib
import zipfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent / "tools"
MANIFEST = "tool.toml"
INDEX = "tools.json"
INDEX_FORMAT = 1
NAMESPACE = "bitmvk"
SHARED_MODULES_DIR = "shared"
APP_CORE_MODULES_DIR = "core"
PACKAGE_FILE_EXTENSIONS = {".toml", ".wgsl", ".luau", ".svg", ".png"}
INCLUDE = re.compile(r'^\s*#include\s*"([^"]+)"', re.M)
FIXED_TIME = (1980, 1, 1, 0, 0, 0)
REGULAR_FILE_MODE = 0o100644


def is_hidden(path: Path) -> bool:
    return any(part.startswith(".") for part in path.parts)


def package_files(package: Path) -> dict[str, Path]:
    files = {}
    for path in package.rglob("*"):
        name = path.relative_to(package)
        if not path.is_file() or is_hidden(name):
            continue
        if path.suffix not in PACKAGE_FILE_EXTENSIONS:
            sys.exit(f"{path}: a package holds only {', '.join(sorted(PACKAGE_FILE_EXTENSIONS))} files")
        files[name.as_posix()] = path
    return files


def shared_file(name: str, named_by: Path) -> Path:
    if name.split("/")[0] != SHARED_MODULES_DIR:
        sys.exit(f"{named_by}: `{name}` is neither in the package nor a shared module")
    if not (TOOLS / name).is_file():
        sys.exit(f"{named_by}: `{name}` not found")
    return TOOLS / name


def shaders_named_by(manifest: dict) -> set[str]:
    kind = manifest["kind"]
    parts = [kind, kind.get("pixel", {}), *kind.get("passes", [])]
    return {part["wgsl"] for part in parts if "wgsl" in part}


def with_shared_modules(files: dict[str, Path], manifest: dict) -> dict[str, Path]:
    named = {name: shared_file(name, files[MANIFEST]) for name in shaders_named_by(manifest) if name not in files}
    files = files | named
    unread = [path for path in files.values() if path.suffix == ".wgsl"]
    while unread:
        wgsl = unread.pop()
        for include in INCLUDE.findall(wgsl.read_text()):
            if include in files or include.split("/")[0] == APP_CORE_MODULES_DIR:
                continue
            files[include] = shared_file(include, wgsl)
            unread.append(files[include])
    return files


def write_zip(zip_path: Path, files: dict[str, Path]) -> bytes:
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_STORED) as z:
        for name, path in sorted(files.items()):
            info = zipfile.ZipInfo(name, FIXED_TIME)
            info.external_attr = REGULAR_FILE_MODE << 16
            z.writestr(info, path.read_bytes())
    return zip_path.read_bytes()


def version_key(version: str) -> list[int]:
    return [int(n) for n in version.split(".")]


def previous_entries(index: Path | None, version: str) -> dict[str, dict]:
    if index is None:
        return {}
    entries = json.loads(index.read_text())["tools"]
    last_released = max((t["released"] for t in entries), key=version_key)
    if version_key(version) <= version_key(last_released):
        sys.exit(f"VERSION {version} must be above {last_released}, the last release that changed a tool")
    return {t["id"]: t for t in entries}


def packed(manifest: Path, previous: dict[str, dict], args: argparse.Namespace) -> dict:
    tool = tomllib.loads(manifest.read_text())
    tool_id = tool["id"]
    if not tool_id.startswith(NAMESPACE + "."):
        sys.exit(f"{manifest}: `{tool_id}` is outside the `{NAMESPACE}` namespace")
    zip_name = f"{tool_id}.zip"
    data = write_zip(args.out / zip_name, with_shared_modules(package_files(manifest.parent), tool))
    sha256 = hashlib.sha256(data).hexdigest()
    old = previous.get(tool_id)
    unchanged = old is not None and old["sha256"] == sha256
    if unchanged:
        stated = {k: old[k] for k in ("rev", "released", "requires")}
    else:
        stated = {
            "rev": old["rev"] + 1 if old else 1,
            "released": args.version,
            "requires": {"package": tool["package"], "app": args.oldest_app},
        }
    print(f"{tool_id}: rev {stated['rev']}{' (unchanged)' if unchanged else ''}, {len(data)} bytes")
    entry = {
        "id": tool_id,
        **stated,
        "name": tool["name"],
        "zip": f"https://github.com/{args.repo}/releases/download/v{args.version}/{zip_name}",
        "sha256": sha256,
        "bytes": len(data),
    }
    return entry | {k: tool[k] for k in ("category",) if k in tool}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--repo", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--oldest-app", required=True)
    parser.add_argument("--previous-index", type=Path)
    args = parser.parse_args()

    previous = previous_entries(args.previous_index, args.version)
    entries = [packed(manifest, previous, args) for manifest in sorted(TOOLS.rglob(MANIFEST))]
    index = {"format": INDEX_FORMAT, "name": "Prism Tools", "namespace": NAMESPACE, "tools": entries}
    (args.out / INDEX).write_text(json.dumps(index, indent=2) + "\n")


if __name__ == "__main__":
    main()
