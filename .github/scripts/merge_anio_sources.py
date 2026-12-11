#!/usr/bin/env python3
"""Deterministic, auditable merge of the uploaded ANIO source and proven overlay."""
from __future__ import annotations

import hashlib
import json
import shutil
import sys
import tempfile
import zipfile
from pathlib import Path, PurePosixPath

ALLOWED_COLLISIONS = {
    "pubspec.yaml": "overlay manifest is the maintained superset (includes audio and test dependencies)",
    "lib/main.dart": "overlay entry point integrates the responsive ANIO dashboard and feature navigation",
    "lib/features/telegram/telegram_page.dart": "overlay contains the validated Telegram UI integration",
    "lib/features/telegram/telegram_service.dart": "overlay contains the validated Telegram service integration",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def dependency_names(path: Path) -> set[str]:
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines()
    try:
        start = next(i for i, line in enumerate(lines) if line.strip() == "dependencies:")
    except StopIteration:
        return set()
    names: set[str] = set()
    for line in lines[start + 1:]:
        if line and not line.startswith(" "):
            break
        if line.startswith("  ") and not line.startswith("    "):
            key = line.strip().split(":", 1)[0]
            if key:
                names.add(key)
    return names


def main() -> None:
    if len(sys.argv) != 4:
        raise SystemExit("usage: merge_anio_sources.py SOURCE.zip OVERLAY_DIR DEST_DIR")
    archive, overlay, destination = map(Path, sys.argv[1:])
    if not archive.is_file() or not overlay.is_dir():
        raise SystemExit("Source archive or overlay directory is missing")
    if destination.exists():
        shutil.rmtree(destination)
    destination.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="anio-source-") as temp:
        extracted = Path(temp)
        with zipfile.ZipFile(archive) as bundle:
            bad = bundle.testzip()
            if bad:
                raise SystemExit(f"Corrupt source archive entry: {bad}")
            members = bundle.namelist()
            for member in members:
                item = PurePosixPath(member)
                if item.is_absolute() or ".." in item.parts:
                    raise SystemExit(f"Unsafe archive path rejected: {member}")
            bundle.extractall(extracted)

        roots = [p for p in extracted.iterdir() if p.is_dir()]
        base = extracted / "mustang720"
        if not base.is_dir():
            raise SystemExit("Archive must contain the expected top-level mustang720/ directory")
        shutil.copytree(base, destination)

    base_dependencies = dependency_names(destination / "pubspec.yaml")
    overlay_dependencies = dependency_names(overlay / "pubspec.yaml")
    missing = sorted(base_dependencies - overlay_dependencies)
    if missing:
        raise SystemExit("Overlay pubspec would drop source dependencies: " + ", ".join(missing))

    collisions: list[dict[str, str]] = []
    overlay_files = sorted(p for p in overlay.rglob("*") if p.is_file())
    for source in overlay_files:
        relative = source.relative_to(overlay).as_posix()
        target = destination / relative
        if target.exists():
            reason = ALLOWED_COLLISIONS.get(relative)
            if reason is None:
                raise SystemExit(f"Unreviewed source collision; refusing silent overwrite: {relative}")
            collisions.append({"path": relative, "resolution": "overlay", "reason": reason})
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)

    manifest = {
        "source_archive": archive.name,
        "source_sha256": sha256(archive),
        "base_file_count": sum(1 for p in destination.rglob("*") if p.is_file()),
        "overlay_file_count": len(overlay_files),
        "reviewed_collisions": collisions,
        "policy": "keep all non-conflicting source modules; overlay only explicitly reviewed integration files; never silently delete source files",
    }
    (destination / ".anio-source-merge-manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print("ANIO source merge passed")
    print(f"Archive SHA-256: {manifest['source_sha256']}")
    print(f"Overlay files: {len(overlay_files)}; reviewed collisions: {len(collisions)}")
    for item in collisions:
        print(f"  {item['path']} -> overlay ({item['reason']})")


if __name__ == "__main__":
    main()
