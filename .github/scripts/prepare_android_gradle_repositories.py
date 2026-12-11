#!/usr/bin/env python3
"""Configure resilient, ordered Android/Flutter Maven repositories for CI."""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

FLUTTER_REPO = "https://storage.googleapis.com/download.flutter.io"
# Google-hosted Maven Central mirrors reduce direct traffic to Maven Central.
CENTRAL_MIRRORS = (
    "https://maven-central-eu.storage-download.googleapis.com/maven2/",
    "https://maven-central.storage-download.googleapis.com/maven2/",
)
PUB_CACHE = Path(os.environ.get("PUB_CACHE", Path.home() / ".pub-cache"))
PROJECT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("src/mustang720")
ANDROID = PROJECT / "android"


def block_end(text: str, opening: int) -> int:
    depth = 0
    quote = None
    escaped = False
    line_comment = False
    block_comment = False
    i = opening
    while i < len(text):
        ch = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if line_comment:
            if ch == "\n":
                line_comment = False
        elif block_comment:
            if ch == "*" and nxt == "/":
                block_comment = False
                i += 1
        elif quote:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == quote:
                quote = None
        elif ch == "/" and nxt == "/":
            line_comment = True
            i += 1
        elif ch == "/" and nxt == "*":
            block_comment = True
            i += 1
        elif ch in ("'", '"'):
            quote = ch
        elif ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    raise SystemExit("Unbalanced Gradle braces while locating repository configuration")


def add_repositories(path: Path, parent_pattern: str, syntax: str, required: bool = True) -> int:
    text = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, text)
    if not parent:
        if required:
            raise SystemExit(f"Required Gradle block /{parent_pattern}/ not found in {path}")
        return 0

    parent_open = text.find("{", parent.start())
    parent_close = block_end(text, parent_open)
    scoped = text[parent_open + 1:parent_close]
    ranges = []
    for match in re.finditer(r"\brepositories\s*\{", scoped):
        opening = parent_open + 1 + scoped.find("{", match.start())
        closing = block_end(text, opening)
        ranges.append((opening, closing))

    if not ranges:
        if required:
            raise SystemExit(f"repositories block missing inside /{parent_pattern}/ in {path}")
        return 0

    declarations = [
        f'maven {{ url = uri("{FLUTTER_REPO}") }}' if syntax == "kotlin"
        else f'maven {{ url "{FLUTTER_REPO}" }}'
    ]
    for mirror in CENTRAL_MIRRORS:
        declarations.append(
            f'maven {{ url = uri("{mirror}") }}' if syntax == "kotlin"
            else f'maven {{ url "{mirror}" }}'
        )

    changed = 0
    # Insert from bottom to top so earlier character offsets remain valid.
    for opening, closing in reversed(ranges):
        body = text[opening + 1:closing]
        missing = [line for line in declarations if line.split('"')[1] not in body]
        if missing:
            insertion = "\n        " + "\n        ".join(missing) + "\n"
            text = text[:opening + 1] + insertion + text[opening + 1:]
            changed += len(missing)

    path.write_text(text, encoding="utf-8")
    verified = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, verified)
    parent_open = verified.find("{", parent.start())
    parent_close = block_end(verified, parent_open)
    scoped = verified[parent_open + 1:parent_close]
    verified_blocks = []
    for match in re.finditer(r"\brepositories\s*\{", scoped):
        opening = parent_open + 1 + scoped.find("{", match.start())
        closing = block_end(verified, opening)
        verified_blocks.append(verified[opening + 1:closing])

    for body in verified_blocks:
        required_urls = [FLUTTER_REPO, *CENTRAL_MIRRORS]
        missing = [url for url in required_urls if url not in body]
        if missing:
            raise SystemExit(f"Repository configuration incomplete in {path}: {missing}")
        if "mavenCentral()" not in body:
            raise SystemExit(f"Maven Central fallback unexpectedly missing in {path}")
    print(f"Verified Flutter + EU/global Maven mirrors + Central fallback: {path} [{parent_pattern}]")
    return changed


def main() -> None:
    if not ANDROID.is_dir():
        raise SystemExit(f"Generated Android project is missing: {ANDROID}")

    groovy = (ANDROID / "build.gradle").is_file()
    root_gradle = ANDROID / ("build.gradle" if groovy else "build.gradle.kts")
    settings_candidates = [ANDROID / "settings.gradle.kts", ANDROID / "settings.gradle"]
    settings = next((p for p in settings_candidates if p.is_file()), None)
    if not root_gradle.is_file() or settings is None:
        raise SystemExit("Expected Android root build.gradle(.kts) and settings.gradle(.kts) were not generated")

    root_syntax = "groovy" if groovy else "kotlin"
    settings_syntax = "kotlin" if settings.suffix == ".kts" else "groovy"
    plugin_syntax = "kotlin" if settings.suffix == ".kts" else "groovy"

    # Resolve buildscript plugins and app dependencies through the same trusted,
    # ordered repository chain. Keep Google and Maven Central as official fallbacks.
    add_repositories(root_gradle, r"\bbuildscript\s*\{", root_syntax, required=False)
    add_repositories(root_gradle, r"\ballprojects\s*\{", root_syntax, required=True)
    add_repositories(settings, r"\bpluginManagement\s*\{", plugin_syntax, required=True)
    add_repositories(
        settings, r"\bdependencyResolutionManagement\s*\{",
        settings_syntax, required=False
    )

    candidates = sorted(
        set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle"))
        | set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle.kts"))
    )
    if not candidates:
        raise SystemExit(f"flutter_secure_storage Android Gradle script not found under {PUB_CACHE}")
    for path in candidates:
        syntax = "kotlin" if path.name.endswith(".kts") else "groovy"
        add_repositories(path, r"\bbuildscript\s*\{", syntax, required=True)

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as out:
            out.write("\n## ANIO Android dependency repository audit\n")
            out.write("- Flutter engine artifacts resolve from the official Flutter Maven repository.\n")
            out.write("- Maven Central dependencies use Google's EU mirror, then global mirror, then official Central fallback.\n")
            out.write("- Root buildscript, plugin management, app dependencies and secure-storage buildscript are checked.\n")
            out.write("- Google Maven and Gradle Plugin Portal declarations are preserved.\n")
    print("ANIO resilient Gradle repository configuration PASSED.")


if __name__ == "__main__":
    main()
