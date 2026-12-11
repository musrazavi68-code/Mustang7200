#!/usr/bin/env python3
"""Deep ANIO source audit: imports, names, Unicode controls, assets, XML and Gradle identity."""
from __future__ import annotations

import json
import os
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path

PROJECT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path("src/mustang720").resolve()
SUMMARY = Path(os.environ.get("GITHUB_STEP_SUMMARY", "/dev/null"))
MANIFEST = PROJECT / "pubspec.yaml"
DART_ROOT = PROJECT / "lib"
errors: list[str] = []
warnings: list[str] = []
counts: Counter[str] = Counter()


def fail(message: str) -> None:
    errors.append(message)


def dependency_names(text: str) -> set[str]:
    result: set[str] = set()
    active = False
    for line in text.splitlines():
        if re.match(r"^(dependencies|dev_dependencies):\s*$", line):
            active = True
            continue
        if active and line and not line.startswith(" "):
            active = False
        if active:
            match = re.match(r"^  ([A-Za-z0-9_]+):", line)
            if match:
                result.add(match.group(1))
    return result


if not MANIFEST.is_file() or not (DART_ROOT / "main.dart").is_file():
    raise SystemExit(f"ANIO project manifest or lib/main.dart missing under {PROJECT}")

pubspec = MANIFEST.read_text(encoding="utf-8")
package_match = re.search(r"(?m)^name:\s*([A-Za-z0-9_]+)\s*$", pubspec)
if not package_match:
    fail("pubspec.yaml has no valid top-level package name")
package_name = package_match.group(1) if package_match else ""
dependencies = dependency_names(pubspec)
dart_files = sorted(DART_ROOT.rglob("*.dart"))
if not dart_files:
    fail("No Dart source files were found")

relative_pattern = re.compile(r"""(?m)^\s*(?:import|export|part)\s+['"]([^'"]+)['"]""")
package_pattern = re.compile(r"""(?m)^\s*(?:import|export|part)\s+['"]package:([^/]+)/""")
declarations = Counter()
declaration_locations: dict[str, list[str]] = {}
for path in dart_files:
    rel = path.relative_to(PROJECT).as_posix()
    counts["dart_files"] += 1
    try:
        raw = path.read_bytes()
        source = raw.decode("utf-8")
    except UnicodeDecodeError as exc:
        fail(f"Invalid UTF-8 in {rel}: {exc}")
        continue
    if b"\x00" in raw:
        fail(f"NUL byte in Dart source: {rel}")
    if "\ufffd" in source:
        fail(f"Unicode replacement character U+FFFD in Dart source: {rel}")
    for ch in source:
        code = ord(ch)
        if (unicodedata.category(ch) == "Cc" and ch not in "\n\r\t") or code in range(0x202A, 0x202F) or code in range(0x2066, 0x206A):
            fail(f"Suspicious control/bidirectional character U+{code:04X} in {rel}")
            break
    for match in relative_pattern.finditer(source):
        uri = match.group(1)
        if ":" in uri or uri.startswith("/"):
            continue
        target = (path.parent / uri).resolve()
        if not target.is_file():
            fail(f"Unresolved local Dart URI: {rel} -> {uri}")
    for match in package_pattern.finditer(source):
        dep = match.group(1)
        if dep not in {"flutter", "flutter_localizations", package_name} and dep not in dependencies:
            fail(f"Package import '{dep}' in {rel} is absent from pubspec dependencies")
    for match in re.finditer(r"(?m)^\s*(?:abstract\s+)?(?:class|enum|mixin|extension\s+type)\s+([A-Za-z][A-Za-z0-9_]*)", source):
        symbol = match.group(1)
        if not symbol.startswith("_"):
            declarations[symbol] += 1
            declaration_locations.setdefault(symbol, []).append(rel)

for symbol, total in declarations.items():
    if total > 1:
        locations = ", ".join(declaration_locations[symbol])
        warnings.append(f"Repeated public Dart symbol '{symbol}' appears in: {locations}")

counts["public_symbols"] = sum(declarations.values())
counts["package_dependencies"] = len(dependencies)

# Check literal local asset paths and pubspec asset declarations.
asset_roots = set()
for match in re.finditer(r"(?m)^\s*assets:\s*$", pubspec):
    tail = pubspec[match.end():]
    for line in tail.splitlines():
        if line and not line.startswith(" "):
            break
        item = re.match(r"^\s+-\s+(.+?)\s*$", line)
        if item:
            asset_roots.add(item.group(1).strip("'\""))
for path in PROJECT.rglob("*.dart"):
    if any(part in {".dart_tool", "build"} for part in path.parts):
        continue
    source = path.read_text(encoding="utf-8", errors="replace")
    for match in re.finditer(r"""(?:Image\.asset|AssetImage|rootBundle\.load)\(\s*['"]([^'"]+)['"]""", source):
        asset = match.group(1)
        if asset.startswith(("http:", "https:", "package:")):
            continue
        if not (PROJECT / asset).is_file() and not any(asset.startswith(root.rstrip("/") + "/") for root in asset_roots):
            fail(f"Referenced local asset is missing or not declared: {path.relative_to(PROJECT)} -> {asset}")

android = PROJECT / "android"
xml_manifest = android / "app/src/main/AndroidManifest.xml"
if not xml_manifest.is_file():
    fail("AndroidManifest.xml missing")
else:
    try:
        root = ET.parse(xml_manifest).getroot()
        android_ns = "{http://schemas.android.com/apk/res/android}"
        app = root.find("application")
        if app is None:
            fail("Android manifest has no application element")
        elif app.attrib.get(android_ns + "label") != "ANIO":
            fail("Android application label is not ANIO")
        if not any(p.attrib.get(android_ns + "name") == "android.permission.INTERNET" for p in root.findall("uses-permission")):
            fail("Android INTERNET permission is missing")
    except ET.ParseError as exc:
        fail(f"AndroidManifest.xml is malformed: {exc}")

gradle_candidates = [android / "app/build.gradle.kts", android / "app/build.gradle"]
gradle_file = next((p for p in gradle_candidates if p.is_file()), None)
if gradle_file is None:
    fail("Android app Gradle build file is missing")
else:
    gradle = gradle_file.read_text(encoding="utf-8")
    if "com.anio.app" not in gradle:
        fail("Android applicationId/namespace does not include com.anio.app")
    if "versionCode = 3" not in gradle and not re.search(r"versionCode\s+3", gradle):
        fail("Android versionCode is not 3")
    if '"0.2.1"' not in gradle:
        fail("Android versionName is not 0.2.1")

merge_manifest = PROJECT / ".anio-source-merge-manifest.json"
if not merge_manifest.is_file():
    fail("Auditable source-merge manifest is missing")
else:
    try:
        merge = json.loads(merge_manifest.read_text(encoding="utf-8"))
        counts["source_archive_files"] = int(merge.get("base_file_count", 0))
        counts["overlay_files"] = int(merge.get("overlay_file_count", 0))
        counts["reviewed_collisions"] = len(merge.get("reviewed_collisions", []))
        if not merge.get("source_sha256"):
            fail("Source merge manifest has no archive SHA-256")
    except (ValueError, TypeError) as exc:
        fail(f"Source merge manifest is invalid JSON: {exc}")

# Inspect repository names and unexpected control characters without rejecting Persian/ZWNJ text.
for path in PROJECT.rglob("*"):
    if not path.is_file():
        continue
    counts["project_files"] += 1
    for part in path.relative_to(PROJECT).parts:
        if any(unicodedata.category(ch) == "Cc" for ch in part):
            fail(f"Control character in project path: {path.relative_to(PROJECT)}")
            break

print("ANIO deep source audit")
for key, value in sorted(counts.items()):
    print(f"  {key}: {value}")
for warning in warnings:
    print("WARNING: " + warning)
for error in errors:
    print("ERROR: " + error)
if errors:
    report = "## ANIO deep source audit — FAILED\n" + "\n".join(f"- {x}" for x in errors[:80]) + "\n"
    with SUMMARY.open("a", encoding="utf-8") as out:
        out.write(report)
    raise SystemExit(f"ANIO deep source audit found {len(errors)} blocking issue(s)")
report = [
    "## ANIO deep source audit — PASSED",
    f"- Project files inspected: {counts['project_files']}",
    f"- Dart files inspected: {counts['dart_files']}",
    f"- Public Dart symbols inventoried: {counts['public_symbols']}",
    f"- Declared package dependencies: {counts['package_dependencies']}",
    f"- Uploaded archive files recorded: {counts['source_archive_files']}",
    f"- Overlay files recorded: {counts['overlay_files']}",
    f"- Reviewed merge collisions: {counts['reviewed_collisions']}",
]
if warnings:
    report.append(f"- Non-blocking repeated public symbol names: {len(warnings)} (see log)")
with SUMMARY.open("a", encoding="utf-8") as out:
    out.write("\n".join(report) + "\n")
print("ANIO deep source audit PASSED")
