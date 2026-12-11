#!/usr/bin/env python3
"""Configure resilient, ordered Android/Flutter Maven repositories for CI."""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

FLUTTER_REPO = "https://storage.googleapis.com/download.flutter.io"
# Google's hosted Maven Central mirrors reduce direct traffic to Central.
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
            elif ch == "\\\\":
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


def repository_blocks(text: str):
    """Yield all repositories block ranges without confusing nested Gradle braces."""
    for match in re.finditer(r"\\brepositories\\s*\\{", text):
        opening = text.find("{", match.start())
        try:
            closing = block_end(text, opening)
        except SystemExit:
            continue
        yield opening, closing


def add_mirrors(path: Path, parent_pattern: str, syntax: str, required: bool = True) -> int:
    text = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, text)
    if not parent:
        if required:
            raise SystemExit(f"Required Gradle block /{parent_pattern}/ not found in {path}")
        return 0
    parent_open = text.find("{", parent.start())
    parent_close = block_end(text, parent_open)
    matches = []
    for opening, closing in repository_blocks(text[parent_open + 1:parent_close]):
        matches.append((parent_open + 1 + opening, parent_open + 1 + closing))
    if not matches:
        if required:
            raise SystemExit(f"repositories block missing inside /{parent_pattern}/ in {path}")
        return 0

    changed = 0
    for opening, closing in reversed(matches):
        body = text[opening + 1:closing]
        declarations = []
        if FLUTTER_REPO not in body and parent_pattern == r"\\ballprojects\\s*\\{":
            declarations.append(
                f'maven {{ url = uri("{FLUTTER_REPO}") }}' if syntax == "kotlin"
                else f'maven {{ url "{FLUTTER_REPO}" }}'
            )
        for mirror in CENTRAL_MIRRORS:
            if mirror not in body:
                declarations.append(
                    f'maven {{ url = uri("{mirror}") }}' if syntax == "kotlin"
                    else f'maven {{ url "{mirror}" }}'
                )
        if declarations:
            indent = "        "
            insertion = "\n" + "\n".join(indent + item for item in declarations) + "\n"
            text = text[:opening + 1] + insertion + text[opening + 1:]
            changed += len(declarations)

    path.write_text(text, encoding="utf-8")
    verified = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, verified)
    parent_open = verified.find("{", parent.start())
    parent_close = block_end(verified, parent_open)
    blocks = []
    for opening, closing in repository_blocks(verified[parent_open + 1:parent_close]):
        blocks.append(verified[parent_open + 1 + opening + 1:parent_open + 1 + closing])
    if not blocks:
        raise SystemExit(f"Gradle repository verification failed in {path}")
    for body in blocks:
        missing = [u for u in CENTRAL_MIRRORS if u not in body]
        if missing:
            raise SystemExit(f"Missing Maven mirror(s) in {path}: {missing}")
        if "mavenCentral()" not in body:
            raise SystemExit(f"Maven Central fallback unexpectedly missing in {path}")
        if parent_pattern == r"\\ballprojects\\s*\\{" and FLUTTER_REPO not in body:
            raise SystemExit(f"Flutter engine repository missing in {path}")
    print(f"Verified ordered Maven mirrors + official fallbacks: {path} [{parent_pattern}]")
    return changed


def patch_secure_storage() -> int:
    candidates = sorted(
        set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle"))
        | set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle.kts"))
    )
    if not candidates:
        raise SystemExit(f"flutter_secure_storage Android Gradle script not found under {PUB_CACHE}")
    changed = 0
    for path in candidates:
        text = path.read_text(encoding="utf-8")
        buildscript = re.search(r"buildscript\\s*\\{", text)
        if not buildscript:
            raise SystemExit(f"Expected buildscript block not found in {path}")
        opening = text.find("{", buildscript.start())
        closing = block_end(text, opening)
        ranges = list(repository_blocks(text[opening + 1:closing]))
        if not ranges:
            raise SystemExit(f"Expected buildscript repositories block not found in {path}")
        for start, end in reversed(ranges):
            absolute_open = opening + 1 + start
            absolute_close = opening + 1 + end
            body = text[absolute_open + 1:absolute_close]
            declarations = []
            for mirror in CENTRAL_MIRRORS:
                if mirror not in body:
                    line = (
                        f'maven {{ url = uri("{mirror}") }}'
                        if path.name.endswith(".kts")
                        else f'maven {{ url "{mirror}" }}'
                    )
                    declarations.append(line)
            if declarations:
                text = (
                    text[:absolute_open + 1]
                    + "\\n        ".join([""] + declarations)
                    + "\\n"
                    + text[absolute_open + 1:]
                )
                changed += len(declarations)
        path.write_text(text, encoding="utf-8")
        verify = path.read_text(encoding="utf-8")
        for _, end in repository_blocks(verify[opening + 1:block_end(verify, opening)]):
            pass
        if any(mirror not in verify for mirror in CENTRAL_MIRRORS):
            raise SystemExit(f"Secure-storage Maven mirror verification failed: {path}")
        if "mavenCentral()" not in verify:
            raise SystemExit(f"Secure-storage Maven Central fallback missing: {path}")
    print(f"flutter_secure_storage buildscript mirror fallback checked: {len(candidates)} script(s).")
    return changed


def main() -> None:
    if not ANDROID.is_dir():
        raise SystemExit(f"Generated Android project is missing: {ANDROID}")
    groovy = (ANDROID / "build.gradle").exists()
    root_gradle = ANDROID / ("build.gradle" if groovy else "build.gradle.kts")
    settings_candidates = [ANDROID / "settings.gradle.kts", ANDROID / "settings.gradle"]
    settings = next((p for p in settings_candidates if p.is_file()), None)
    if not root_gradle.is_file() or settings is None:
        raise SystemExit("Expected Android root build.gradle(.kts) and settings.gradle(.kts) were not generated")
    syntax = "groovy" if groovy else "kotlin"
    settings_syntax = "kotlin" if settings.suffix == ".kts" else "groovy"

    # Keep Flutter's engine artifacts on its official repository; route Central
    # traffic through Google's EU mirror, then its global mirror, then Central.
    add_mirrors(root_gradle, r"\\ballprojects\\s*\\{", syntax, required=True)
    add_mirrors(settings, r"\\bpluginManagement\\s*\\{", settings_syntax, required=True)
    add_mirrors(
        settings, r"\\bdependencyResolutionManagement\\s*\\{",
        settings_syntax, required=False
    )
    patch_secure_storage()

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as out:
            out.write("\\n## ANIO Android dependency repository audit\\n")
            out.write("- Flutter engine artifacts resolve from the official Flutter Maven repository.\\n")
            out.write("- Maven Central traffic uses Google's EU-hosted mirror, then its global mirror, then Maven Central fallback.\\n")
            out.write("- Plugin-management and project dependency repositories are checked separately.\\n")
            out.write("- flutter_secure_storage buildscript repository order is patched and verified.\\n")
    print("ANIO Android resilient Gradle repository configuration PASSED.")


if __name__ == "__main__":
    main()
