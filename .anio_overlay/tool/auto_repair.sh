#!/usr/bin/env bash
# ANIO deterministic progressive repair + quality gate.
# Safe automated edits only; semantic fixes remain explicit code changes.
set -Eeuo pipefail

if [[ -f pubspec.yaml ]]; then
  :
elif [[ -f "${GITHUB_WORKSPACE:-.}/src/mustang720/pubspec.yaml" ]]; then
  cd "${GITHUB_WORKSPACE}/src/mustang720"
else
  echo "ANIO repair engine: pubspec.yaml not found from $PWD" >&2
  exit 2
fi

SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
LOG_DIR="${RUNNER_TEMP:-/tmp}/anio-diagnostics"
mkdir -p "$LOG_DIR"

echo "=== ANIO failure-triage self tests ==="
python3 tool/test_diagnose_flutter_failures.py 2>&1 | tee "$LOG_DIR/failure-triage-self-test.log"

# Apply Android Keystore, HTTPS-only proxy, and backup/network policy hardening.
python3 tool/apply_security_hardening.py
python3 - <<'PY'
from pathlib import Path
manifest = Path("android/app/src/main/AndroidManifest.xml").read_text(encoding="utf-8")
network = Path("android/app/src/main/res/xml/network_security_config.xml").read_text(encoding="utf-8")
proxy = Path("lib/features/connect/proxy_service.dart").read_text(encoding="utf-8")
checks = {
    "Android app backup disabled": 'android:allowBackup="false"' in manifest,
    "Android cleartext traffic disabled": 'android:usesCleartextTraffic="false"' in manifest,
    "Network security config denies cleartext": 'cleartextTrafficPermitted="false"' in network,
    "Proxy cache encrypted": "SecureJsonStore('anio.proxy.cache.v1')" in proxy,
    "Proxy source list encrypted": "_sourcesKey" in proxy and "_saveSources()" in proxy,
    "Proxy source URLs require HTTPS": "uri.scheme == 'https'" in proxy,
    "Legacy plaintext proxy file cleanup": "_legacyStore.delete()" in proxy,
}
failed = [name for name, ok in checks.items() if not ok]
if failed:
    raise SystemExit("ANIO security audit failed: " + ", ".join(failed))
print("ANIO security audit passed: " + "; ".join(checks))
PY
{
  echo "## ANIO progressive repair engine"
  echo "- Safe repair: dart fix --apply + Dart formatting."
  echo "- Verification: Flutter analyzer, source consistency, dependency graph."
  echo "- Maximum repair/analyze passes: 3; early stop only when source is unchanged."
} >> "$SUMMARY"

echo "=== ANIO toolchain ==="
flutter --version | tee "$LOG_DIR/flutter-version.txt"
dart --version 2>&1 | tee "$LOG_DIR/dart-version.txt"
test -f pubspec.yaml
test -f pubspec.lock || { echo "pubspec.lock missing after flutter pub get" | tee "$LOG_DIR/fatal.txt"; exit 2; }

echo "=== Dependency graph ==="
flutter pub deps --style=compact > "$LOG_DIR/pub-deps.txt"
if grep -Eiq 'version solving failed|pub get failed' "$LOG_DIR/pub-deps.txt"; then
  echo "Dependency graph validation failed." | tee "$LOG_DIR/fatal.txt"
  exit 3
fi

source_digest() {
  python3 - <<'PY'
from pathlib import Path
import hashlib
h = hashlib.sha256()
for root_name in ("lib", "test"):
    root = Path(root_name)
    if not root.exists():
        continue
    for path in sorted(root.rglob("*.dart")):
        h.update(str(path).encode("utf-8"))
        h.update(path.read_bytes())
print(h.hexdigest())
PY
}

PASS=1
ANALYZE_CODE=1
REPAIR_SECONDS=0
STOP_REASON="maximum repair passes reached"
while [[ "$PASS" -le 3 ]]; do
  echo "=== Repair/analyze pass $PASS of 3 ==="
  START=$SECONDS
  BEFORE="$(source_digest)"

  dart fix --apply 2>&1 | tee "$LOG_DIR/dart-fix-$PASS.log"
  if [[ -d test ]]; then
    dart format lib test 2>&1 | tee "$LOG_DIR/dart-format-$PASS.log"
  else
    dart format lib 2>&1 | tee "$LOG_DIR/dart-format-$PASS.log"
  fi
  AFTER="$(source_digest)"

  set +e
  flutter analyze --no-pub 2>&1 | tee "$LOG_DIR/flutter-analyze-$PASS.log"
  ANALYZE_CODE=${PIPESTATUS[0]}
  set -e

  DURATION=$((SECONDS - START))
  REPAIR_SECONDS=$((REPAIR_SECONDS + DURATION))
  echo "- Pass $PASS duration: ${DURATION}s (analyzer exit: $ANALYZE_CODE)." >> "$SUMMARY"

  if [[ "$ANALYZE_CODE" -eq 0 ]]; then
    STOP_REASON="analyzer passed"
    break
  fi
  if [[ "$BEFORE" == "$AFTER" ]]; then
    STOP_REASON="no source changes from safe repairs; repeated passes skipped"
    echo "$STOP_REASON"
    break
  fi
  PASS=$((PASS + 1))
done

echo "- Repair/analyze passes executed: $((PASS > 3 ? 3 : PASS))." >> "$SUMMARY"
echo "- Total repair/analyze time: ${REPAIR_SECONDS}s." >> "$SUMMARY"
echo "- Stop reason: $STOP_REASON." >> "$SUMMARY"

if [[ "$ANALYZE_CODE" -ne 0 ]]; then
  echo "- Static analysis: **FAILED** after $((PASS > 3 ? 3 : PASS)) pass(es)." >> "$SUMMARY"
  LATEST_PASS=$((PASS > 3 ? 3 : PASS))
  python3 tool/diagnose_flutter_failures.py "$LOG_DIR/flutter-analyze-$LATEST_PASS.log" --label "ANIO analyzer failure diagnosis" || true
  cat "$LOG_DIR"/flutter-analyze-*.log
  exit "$ANALYZE_CODE"
fi

echo "=== Final formatting gate ==="
if [[ -d test ]]; then
  dart format --output=none --set-exit-if-changed lib test 2>&1 | tee "$LOG_DIR/final-format-check.log"
else
  dart format --output=none --set-exit-if-changed lib 2>&1 | tee "$LOG_DIR/final-format-check.log"
fi

echo "=== Source consistency audit ==="
python3 - <<'PY'
from pathlib import Path
import re
root = Path.cwd()
manifest = (root / "pubspec.yaml").read_text(encoding="utf-8")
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
    data = file.read_bytes()
    if b"\x00" in data:
        raise SystemExit(f"ANIO audit: NUL byte in {file}")
print(f"ANIO audit passed: {len(dart_files)} Dart files inspected")
PY

echo "- Source consistency audit: **PASSED**." >> "$SUMMARY"
echo "ANIO progressive repair engine completed successfully."
