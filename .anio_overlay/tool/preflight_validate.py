#!/usr/bin/env python3
"""ANIO deterministic preflight evaluator.

Runs after the source archive and overlay are assembled, before Flutter builds.
It applies the deterministic security baseline, then checks project layout,
required news UI integration, taxonomy tests, and source-path safety.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

import os
import subprocess

PROJECT = Path(__file__).resolve().parents[1]
ROOT = PROJECT.parent.parent
SUMMARY = Path(os.environ.get("GITHUB_STEP_SUMMARY", "/dev/null"))

REQUIRED = {
    "Flutter manifest": PROJECT / "pubspec.yaml",
    "application entrypoint": PROJECT / "lib" / "main.dart",
    "news category classifier": PROJECT / "lib" / "features" / "news" / "news_category_style.dart",
    "news list page": PROJECT / "lib" / "features" / "news" / "news_page.dart",
    "assistant news preview": PROJECT / "lib" / "features" / "assistant" / "news_assistant_panel.dart",
    "category tests": PROJECT / "test" / "news_category_style_test.dart",
    "responsive tests": PROJECT / "test" / "responsive_test.dart",
    "automatic repair script": PROJECT / "tool" / "auto_repair.sh",
    "security hardening script": PROJECT / "tool" / "apply_security_hardening.py",
    "news repair script": PROJECT / "tool" / "apply_news_repairs.py",
    "weather payload validator": PROJECT / "lib" / "features" / "extra" / "weather_payload_validator.dart",
    "weather payload regression tests": PROJECT / "test" / "weather_payload_validator_test.dart",
    "Ludo turn-rule tests": PROJECT / "test" / "ludo_rules_test.dart",
}

def fail(message: str) -> None:
    print(f"ANIO PREFLIGHT ERROR: {message}", file=sys.stderr)
    raise SystemExit(1)

def main() -> None:
    print(f"ANIO preflight project: {PROJECT}")
    missing = [label for label, path in REQUIRED.items() if not path.is_file()]
    if missing:
        fail("missing required project files: " + ", ".join(missing))

    # Apply security transformations before dependency resolution and build.
    subprocess.run([sys.executable, str(PROJECT / "tool" / "apply_security_hardening.py")], check=True)

    manifest = (PROJECT / "pubspec.yaml").read_text(encoding="utf-8")
    classifier = (PROJECT / "lib/features/news/news_category_style.dart").read_text(encoding="utf-8")
    news_page = (PROJECT / "lib/features/news/news_page.dart").read_text(encoding="utf-8")
    assistant = (PROJECT / "lib/features/assistant/news_assistant_panel.dart").read_text(encoding="utf-8")
    proxy = (PROJECT / "lib/features/connect/proxy_service.dart").read_text(encoding="utf-8")
    store = (PROJECT / "lib/core/store.dart").read_text(encoding="utf-8")
    category_tests = (PROJECT / "test/news_category_style_test.dart").read_text(encoding="utf-8")
    repair = (PROJECT / "tool/apply_news_repairs.py").read_text(encoding="utf-8")

    checks = {
        "Flutter test dependency declared": bool(re.search(r"(?m)^\s*flutter_test:\s*$", manifest)),
        "Android Keystore-backed secure storage dependency": "flutter_secure_storage:" in manifest,
        "proxy cache uses encrypted storage": "SecureJsonStore('anio.proxy.cache.v1')" in proxy,
        "proxy source URLs use encrypted storage": "_saveSources()" in proxy and "_sourcesKey" in proxy,
        "plaintext proxy cache migration is present": "_legacyStore" in proxy and "proxies.json" in proxy,
        "proxy source transport is HTTPS-only": "uri.scheme == 'https'" in proxy,
        "secure JSON vault is implemented": "class SecureJsonStore" in store,
        "category resolver present": "forArticle(" in classifier and "class NewsCategoryStyle" in classifier,
        "safe whole-phrase matching present": "_containsPhrase" in classifier,
        "main news cards use category frame": "NewsCategoryFrame(" in news_page,
        "assistant previews use category frame": "NewsCategoryFrame(" in assistant,
        "unclassified-news regression test present": "unclassified stories use a readable general-news frame" in category_tests,
        "Arabic/Persian normalization test present": "Arabic yeh and kaf variants normalize" in category_tests,
        "repair script checks taxonomy in correct path": 'lib / "news_category_style.dart"' in repair,
        "weather UI validates API arrays before indexing": "isValidOpenMeteoPayload(payload)" in (PROJECT / "lib/features/extra/extra_hub.dart").read_text(encoding="utf-8"),
        "weather validator rejects mismatched parallel arrays": "lists.any((list) => list.length != length)" in (PROJECT / "lib/features/extra/weather_payload_validator.dart").read_text(encoding="utf-8"),
        "Ludo robot extra rolls use an iterative loop": "while (mounted && !won && turn == 1)" in (PROJECT / "lib/features/extra/extra_hub.dart").read_text(encoding="utf-8"),
        "Ludo robot move avoids recursive continuation": "movePawn(choice, continueRobot: false)" in (PROJECT / "lib/features/extra/extra_hub.dart").read_text(encoding="utf-8"),
    }
    failed = [label for label, passed in checks.items() if not passed]
    if failed:
        fail("failed checks: " + ", ".join(failed))

    # Resolve every relative Dart import/export/part before invoking Flutter.
    # This catches overlay/archive mismatches that a file-presence check misses.
    dart_files = sorted((PROJECT / "lib").rglob("*.dart"))
    missing_imports = []
    import_pattern = re.compile(r"""(?m)^\s*(?:import|export|part)\s+['"]([^'"]+)['"]""")
    for dart_file in dart_files:
        source = dart_file.read_text(encoding="utf-8")
        for match in import_pattern.finditer(source):
            uri = match.group(1)
            if ":" in uri or uri.startswith("/"):
                continue
            target = (dart_file.parent / uri).resolve()
            if not target.is_file():
                missing_imports.append(
                    f"{dart_file.relative_to(PROJECT)} -> {uri}"
                )
    if missing_imports:
        fail("unresolved relative Dart imports: " + "; ".join(missing_imports[:20]))

    # Catch the exact duplicated-path regression seen in earlier Actions runs.
    bad_fragments = (
        'lib / "features" / "news" / "features" / "news"',
        'lib/features/news/features/news',
        'features/news/features/news',
    )
    for path in (PROJECT / "tool").glob("*.py"):
        if path.resolve() == Path(__file__).resolve():
            continue
        source = path.read_text(encoding="utf-8")
        if any(fragment in source for fragment in bad_fragments):
            fail(f"duplicated news path detected in {path.relative_to(PROJECT)}")

    lines = [
        "## ANIO preflight evaluator",
        "- Result: **PASSED**",
        f"- Project root: {PROJECT.relative_to(ROOT)}",
        f"- Checks passed: {len(checks) + len(REQUIRED) + 2}",
        f"- Dart source files checked for local imports: {len(dart_files)}",
        "- Required source/test files: present",
        "- News list and assistant frame integration: present",
        "- Category regression tests: present",
        "- Proxy secrets and source URLs: Android Keystore-backed encrypted storage",
        "- Legacy plaintext proxy cache: one-time migration and cleanup",
        "- Proxy source transport: HTTPS only",
        "- Relative Dart imports/exports/parts: resolved",
        "- Duplicate-path regression: not detected",
    ]
    with SUMMARY.open("a", encoding="utf-8") as stream:
        stream.write("\n".join(lines) + "\n")
    print("ANIO preflight PASSED")

if __name__ == "__main__":
    main()
