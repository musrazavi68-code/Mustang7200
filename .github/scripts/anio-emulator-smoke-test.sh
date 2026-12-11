#!/usr/bin/env bash
set -Eeuo pipefail

APK="${GITHUB_WORKSPACE:-$PWD}/src/mustang720/build/app/outputs/flutter-apk/Anio-x86_64.apk"
FULL_LOG="$RUNNER_TEMP/anio-full-logcat.log"
FILTERED_LOG="$RUNNER_TEMP/anio-startup-diagnostics.log"

finish() {
  local rc=$?
  trap - EXIT
  set +e
  adb logcat -d -v threadtime > "$FULL_LOG" 2>&1
  adb logcat -d -s AndroidRuntime:E flutter:I ActivityTaskManager:E PackageManager:E > "$FILTERED_LOG" 2>&1
  echo "ANIO emulator diagnostic capture finished (script exit: $rc)."
  exit "$rc"
}
trap finish EXIT

test -f "$APK"
echo "=== Emulator device compatibility ==="
adb wait-for-device
adb shell getprop ro.build.version.sdk
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.product.cpu.abilist
echo "=== APK native ABI contents ==="
unzip -l "$APK" | grep -E 'lib/[^/]+/[^/]+\.so' || true
echo "=== Install APK ==="
adb install -r "$APK"
adb shell dumpsys package com.anio.app | grep -E 'versionName|versionCode|primaryCpuAbi|secondaryCpuAbi|pkgFlags' || true
adb logcat -c
adb shell am force-stop com.anio.app
echo "=== Resolve and launch application activity ==="
adb shell cmd package resolve-activity --brief com.anio.app || true
adb shell monkey -p com.anio.app 1
sleep 20
echo "=== ANIO startup diagnostics ==="
cat "$FILTERED_LOG" 2>/dev/null || true
ANIO_PID="$(adb shell pidof com.anio.app | tr -d '\r' || true)"
if [[ -z "$ANIO_PID" ]]; then
  echo "::error::ANIO installed but its process did not remain alive. Crash and activity diagnostics follow."
  grep -Ei -C 4 'FATAL EXCEPTION|AndroidRuntime|com\.anio\.app|INSTALL_FAILED|Unable to|Exception|SIG[A-Z]+' "$FULL_LOG" | tail -n 240 || true
  exit 1
fi
echo "ANIO installed and remained running after launch (PID: $ANIO_PID)."
