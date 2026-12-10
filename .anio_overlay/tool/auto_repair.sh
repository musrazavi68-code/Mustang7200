#!/usr/bin/env bash
# ANIO automatic pre-build repair and diagnostics.
# Safe, deterministic Dart fixes only; no source rewrite by an external AI service.
set -uo pipefail
cd "${GITHUB_WORKSPACE:-.}/src/mustang720"

SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
echo "## ANIO automatic repair engine" >> "$SUMMARY"

echo "Running dart fix --apply (safe analyzer-assisted fixes)..."
dart fix --apply || true

echo "Formatting Dart sources..."
dart format lib test 2>&1 | tee /tmp/anio-format.log || true

echo "Running Flutter static analysis..."
set +e
flutter analyze --no-pub 2>&1 | tee /tmp/anio-analyze.log
ANALYZE_CODE=${PIPESTATUS[0]}
set -e
echo "- Initial flutter analyze exit code: $ANALYZE_CODE" >> "$SUMMARY"

# Retry safe fixes once if analysis found issues, then analyze again.
if [[ "$ANALYZE_CODE" -ne 0 ]]; then
  echo "Analysis reported issues; retrying safe Dart fixes and formatting..."
  dart fix --apply || true
  dart format lib test 2>&1 | tee /tmp/anio-format-retry.log || true
  set +e
  flutter analyze --no-pub 2>&1 | tee /tmp/anio-analyze-retry.log
  ANALYZE_CODE=${PIPESTATUS[0]}
  set -e
fi

if [[ "$ANALYZE_CODE" -ne 0 ]]; then
  echo "- Final static analysis: FAILED; stopping before release artifacts." >> "$SUMMARY"
  echo "$ANALYZE_CODE" > /tmp/anio-analyze-exit-code
  exit "$ANALYZE_CODE"
fi

echo "- Final static analysis: PASSED." >> "$SUMMARY"
echo "$ANALYZE_CODE" > /tmp/anio-analyze-exit-code
dart format --output=none --set-exit-if-changed lib test
