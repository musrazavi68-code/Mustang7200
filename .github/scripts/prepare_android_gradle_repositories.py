#!/usr/bin/env python3
"""Configure Flutter engine and Maven repositories before Android dependency resolution."""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

FLUTTER_REPO = "https://storage.googleapis.com/download.flutter.io"
CENTRAL_MIRROR = "https://maven-central.storage-download.googleapis.com/maven2/"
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


def ensure_repositories(path: Path, parent_pattern: str, syntax: str, require: bool = True) -> bool:
    text = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, text)
    if not parent:
        if require:
            raise SystemExit(f"Required Gradle block /{parent_pattern}/ not found in {path}")
        return False
    parent_open = text.find("{", parent.start())
    parent_close = block_end(text, parent_open)
    repo = re.search(r"\brepositories\s*\{", text[parent_open + 1:parent_close])
    if not repo:
        if require:
            raise SystemExit(f"repositories block missing inside {parent_pattern} in {path}")
        return False
    repo_open = parent_open + 1 + repo.end() - 1
    repo_close = block_end(text, repo_open)
    body = text[repo_open + 1:repo_close]
    if syntax == "kotlin":
        declarations = [
            f'maven {{ url = uri("{FLUTTER_REPO}") }}',
            f'maven {{ url = uri("{CENTRAL_MIRROR}") }}',
        ]
    else:
        declarations = [
            f'maven {{ url "{FLUTTER_REPO}" }}',
            f'maven {{ url "{CENTRAL_MIRROR}" }}',
        ]
    missing = []
    if FLUTTER_REPO not in body:
        missing.append(declarations[0])
    if CENTRAL_MIRROR not in body:
        missing.append(declarations[1])
    if missing:
        indent = "        "
        insertion = "\n" + "\n".join(indent + item for item in missing) + "\n"
        text = text[:repo_open + 1] + insertion + text[repo_open + 1:]
        path.write_text(text, encoding="utf-8")
    check = path.read_text(encoding="utf-8")
    parent = re.search(parent_pattern, check)
    parent_open = check.find("{", parent.start())
    parent_close = block_end(check, parent_open)
    repo = re.search(r"\brepositories\s*\{", check[parent_open + 1:parent_close])
    repo_open = parent_open + 1 + repo.end() - 1
    repo_close = block_end(check, repo_open)
    verified = check[repo_open + 1:repo_close]
    if FLUTTER_REPO not in verified or CENTRAL_MIRROR not in verified:
        raise SystemExit(f"Gradle repository verification failed in {path} ({parent_pattern})")
    if "mavenCentral()" not in verified:
        raise SystemExit(f"Maven Central fallback unexpectedly missing in {path} ({parent_pattern})")
    print(f"Configured Flutter engine + Maven Central mirror: {path} [{parent_pattern}]")
    return bool(missing)


def patch_secure_storage() -> int:
    candidates = sorted(set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle")) |
                        set(PUB_CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle.kts")))
    if not candidates:
        raise SystemExit(f"flutter_secure_storage Android Gradle script not found under {PUB_CACHE}")
    changed = 0
    for path in candidates:
        text = path.read_text(encoding="utf-8")
        buildscript = re.search(r"buildscript\s*\{", text)
        if not buildscript:
            raise SystemExit(f"Expected buildscript block not found in {path}")
        opening = text.find("{", buildscript.start())
        closing = block_end(text, opening)
        repo = re.search(r"\brepositories\s*\{", text[opening + 1:closing])
        if not repo:
            raise SystemExit(f"Expected buildscript repositories block not found in {path}")
        repo_open = opening + 1 + repo.end() - 1
        repo_close = block_end(text, repo_open)
        body = text[repo_open + 1:repo_close]
        if CENTRAL_MIRROR not in body:
            line = (f'maven {{ url = uri("{CENTRAL_MIRROR}") }}'
                    if path.name.endswith(".kts")
                    else f'maven {{ url "{CENTRAL_MIRROR}" }}')
            text = text[:repo_open + 1] + "\n        " + line + text[repo_open + 1:]
            path.write_text(text, encoding="utf-8")
            changed += 1
        verify = path.read_text(encoding="utf-8")
        if CENTRAL_MIRROR not in verify or "mavenCentral()" not in verify:
            raise SystemExit(f"Secure-storage Maven fallback verification failed: {path}")
    print(f"Secure-storage Gradle fallback checked: {len(candidates)} script(s), {changed} changed.")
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

    ensure_repositories(root_gradle, r"\ballprojects\s*\{", syntax, require=True)
    # Plugin and dependency resolution repositories are separate in modern Gradle.
    settings_syntax = "kotlin" if settings.suffix == ".kts" else "groovy"
    ensure_repositories(settings, r"\bpluginManagement\s*\{", settings_syntax, require=True)
    ensure_repositories(settings, r"\bdependencyResolutionManagement\s*\{",
                        settings_syntax, require=False)
    patch_secure_storage()

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as out:
            out.write("\n## ANIO Android dependency repository audit\n")
            out.write("- Flutter engine Maven repository configured before Maven Central.\n")
            out.write("- Google-hosted Maven Central mirror configured; original Maven Central retained as fallback.\n")
            out.write("- Plugin-management and app dependency repositories inspected.\n")
            out.write("- flutter_secure_storage buildscript repository order checked.\n")
    print("ANIO Android Gradle repository configuration PASSED.")


if __name__ == "__main__":
    main()
