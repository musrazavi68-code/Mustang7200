#!/usr/bin/env python3
"""Put a Maven Central mirror first in flutter_secure_storage's Android buildscript."""
from __future__ import annotations

import os
import re
from pathlib import Path

MIRROR = 'maven { url "https://maven-central.storage-download.googleapis.com/maven2/" }'
CACHE = Path(os.environ.get("PUB_CACHE", Path.home() / ".pub-cache"))
candidates = sorted(CACHE.glob("hosted/pub.dev/flutter_secure_storage-*/android/build.gradle"))
if not candidates:
    raise SystemExit(f"flutter_secure_storage Android Gradle script not found under {CACHE}")

changed = 0
for path in candidates:
    text = path.read_text(encoding="utf-8")
    if MIRROR in text:
        continue
    buildscript = re.search(r"buildscript\\s*\\{", text)
    if not buildscript:
        raise SystemExit(f"Expected buildscript block not found in {path}")
    repositories = re.search(r"repositories\\s*\\{", text[buildscript.end():])
    if not repositories:
        raise SystemExit(f"Expected buildscript repositories block not found in {path}")
    insert_at = buildscript.end() + repositories.end()
    text = text[:insert_at] + "\\n        " + MIRROR + text[insert_at:]
    path.write_text(text, encoding="utf-8")
    changed += 1

# Fail closed if a future plugin version changes its Gradle layout unexpectedly.
for path in candidates:
    text = path.read_text(encoding="utf-8")
    if MIRROR not in text:
        raise SystemExit(f"Maven Central mirror verification failed for {path}")
    if "mavenCentral()" not in text:
        raise SystemExit(f"Original Maven Central fallback unexpectedly missing from {path}")

print(f"ANIO Gradle dependency fallback configured for {len(candidates)} secure-storage plugin version(s); modified {changed}.")
print("Google-hosted Maven Central mirror is first; Maven Central remains as fallback.")
