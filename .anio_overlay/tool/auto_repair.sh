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
  echo "- Repair rounds allowed: 3"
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

# Analyze and repair up to three passes. Every pass has its own retained log.
PASS=1
ANALYZE_CODE=1
while [[ "$PASS" -le 3 ]]; do
  echo "=== Repair/analyze pass $PASS of 3 ==="
  dart fix --apply 2>&1 | tee "$LOG_DIR/dart-fix-$PASS.log"
  dart format lib test 2>&1 | tee "$LOG_DIR/dart-format-$PASS.log"

  set +e
  flutter analyze --no-pub 2>&1 | tee "$LOG_DIR/flutter-analyze-$PASS.log"
  ANALYZE_CODE=${PIPESTATUS[0]}
  set -e

  if [[ "$ANALYZE_CODE" -eq 0 ]]; then
    echo "- Static analysis: PASSED on pass $PASS." >> "$SUMMARY"
    break
  fi

  echo "- Static analysis: issues remain after pass $PASS (exit $ANALYZE_CODE)." >> "$SUMMARY"
  PASS=$((PASS + 1))
done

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
