#!/usr/bin/env bash
# ANIO end-to-end Dart quality gate and deterministic repair loop.
# This is not an AI that invents code: it applies analyzer-provided safe fixes,
# formats source, reruns analysis, and preserves complete diagnostics per pass.
set -Eeuo pipefail
if [[ -f "pubspec.yaml" ]]; then
  : # Workflow already starts this step in the Flutter project directory.
elif [[ -f "${GITHUB_WORKSPACE:-.}/src/mustang720/pubspec.yaml" ]]; then
  cd "${GITHUB_WORKSPACE}/src/mustang720"
else
  echo "ANIO repair engine: cannot locate pubspec.yaml from $PWD" >&2
  exit 2
fi

SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
LOG_DIR="${RUNNER_TEMP:-/tmp}/anio-diagnostics"
mkdir -p "$LOG_DIR"
exec 3>&1
{
  echo "## ANIO automatic repair engine"
  echo "- Scope: source formatting, analyzer diagnostics, safe Dart fixes, dependency state."
  echo "- Repair rounds allowed: up to 3 (early stop when safe fixes make no source changes)"
  echo "- Source edits are limited to `dart fix --apply` and `dart format`."
} >> "$SUMMARY"

echo "=== ANIO environment ==="
flutter --version | tee "$LOG_DIR/flutter-version.txt"
dart --version 2>&1 | tee "$LOG_DIR/dart-version.txt"
test -f pubspec.yaml
test -f pubspec.lock || {
  echo "pubspec.lock missing after dependency resolution" | tee "$LOG_DIR/fatal.txt"
  exit 2
}

echo "=== Dependency graph validation ==="
flutter pub deps --style=compact > "$LOG_DIR/pub-deps.txt"
if grep -Eiq 'dependency is overridden|version solving failed|pub get failed' "$LOG_DIR/pub-deps.txt"; then
  echo "Dependency graph contains a solver/override failure." | tee "$LOG_DIR/fatal.txt"
  exit 3
fi
echo "- Flutter/Dart versions captured; dependency graph resolved." >> "$SUMMARY"

# Progressive repair: hash the Dart tree before/after safe fixes. If a pass
# cannot change source, stop instead of wasting minutes repeating the same analysis.
source_digest() {
  python3 - <<'PY'
from pathlib import Path
import hashlib
root = Path("lib")
h = hashlib.sha256()
for path in sorted(root.rglob("*.dart")):
    h.update(str(path).encode())
    h.update(path.read_bytes())
print(h.hexdigest())
PY
}

PASS=1
ANALYZE_CODE=1
REPAIR_SECONDS=0
while [[ "$PASS" -le 3 ]]; do
  echo "=== Progressive repair/analyze pass $PASS of 3 ==="
  PASS_START=$SECONDS
  BEFORE_DIGEST="$(source_digest)"

  dart fix --apply 2>&1 | tee "$LOG_DIR/dart-fix-$PASS.log"
  dart format lib test 2>&1 | tee "$LOG_DIR/dart-format-$PASS.log"
  AFTER_DIGEST="$(source_digest)"

  set +e
  flutter analyze --no-pub 2>&1 | tee "$LOG_DIR/flutter-analyze-$PASS.log"
  ANALYZE_CODE=${PIPESTATUS[0]}
  set -e

  PASS_DURATION=$((SECONDS - PASS_START))
  REPAIR_SECONDS=$((REPAIR_SECONDS + PASS_DURATION))
  echo "- Pass $PASS duration: ${PASS_DURATION}s." >> "$SUMMARY"

  if [[ "$ANALYZE_CODE" -eq 0 ]]; then
    echo "- Static analysis: PASSED on pass $PASS." >> "$SUMMARY"
    break
  fi

  echo "- Static analysis: issues remain after pass $PASS (exit $ANALYZE_CODE)." >> "$SUMMARY"
  if [[ "$BEFORE_DIGEST" == "$AFTER_DIGEST" ]]; then
    echo "No Dart source changed during pass $PASS; stopping repeated analysis early."
    echo "- Progressive stop: no source changes from safe fixes; repeated passes skipped." >> "$SUMMARY"
    break
  fi
  PASS=$((PASS + 1))
done
echo "- Total progressive repair/analyze time: ${REPAIR_SECONDS}s." >> "$SUMMARY"

if [[ "$ANALYZE_CODE" -ne 0 ]]; then
  {
    echo "- Static analysis: **FAILED after 3 repair passes**."
    echo "- Diagnostic logs retained in the workflow run."
  } >> "$SUMMARY"
  cat "$LOG_DIR"/flutter-analyze-*.log
  exit "$ANALYZE_CODE"
fi

echo "=== Formatting gate ==="
dart format --output=none --set-exit-if-changed lib test 2>&1 | tee "$LOG_DIR/final-format-check.log"

echo "=== Source consistency audit ==="
python3 - <<'PY'
from pathlib import Path
import re
root = Path.cwd()
manifest = (root / "pubspec.yaml").read_text()
entry = root / "lib/main.dart"
if not entry.is_file():
    raise SystemExit("ANIO audit: lib/main.dart is missing")
if not re.search(r"(?m)^name:[ \t]*[A-Za-z0-9_]+", manifest):
    raise SystemExit("ANIO audit: pubspec package name is invalid")
if "flutter:" not in manifest:
    raise SystemExit("ANIO audit: Flutter SDK dependency is missing")
dart_files = list((root / "lib").rglob("*.dart"))
if not dart_files:
    raise SystemExit("ANIO audit: no Dart source files found")
for file in dart_files:
    text = file.read_text(errors="replace")
    if chr(0) in text:
        raise SystemExit(f"ANIO audit: NUL byte in {file}")
print(f"ANIO source audit passed: {len(dart_files)} Dart files inspected")
PY

echo "- Source consistency audit: PASSED." >> "$SUMMARY"
echo "ANIO automatic repair engine completed successfully."
