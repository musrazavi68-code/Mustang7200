#!/usr/bin/env bash
set -Eeuo pipefail

# ANIO universal multi-ABI APK builder and verifier.
# Usage: bash tool/build_android_arm64.sh [project-directory]
PROJECT_DIR="${1:-.}"
EXPECTED_PKG="${ANIO_EXPECTED_PACKAGE:-com.anio.app}"
EXPECTED_VERSION_NAME="${ANIO_VERSION_NAME:-0.2.1}"
EXPECTED_VERSION_CODE="${ANIO_VERSION_CODE:-3}"
EXPECTED_MIN_SDK="${ANIO_MIN_SDK:-24}"
EXPECTED_TARGET_SDK="${ANIO_TARGET_SDK:-36}"
BUILD_MODE="${ANIO_BUILD_MODE:-debug}"
REQUIRE_RELEASE_SIGNING="${REQUIRE_RELEASE_SIGNING:-0}"

cd "$PROJECT_DIR"
for command in flutter python3 unzip sha256sum; do
  command -v "$command" >/dev/null 2>&1 || { echo "ERROR: missing command: $command" >&2; exit 1; }
done

echo "=== ANIO multi-architecture build preflight ==="
test -f pubspec.yaml || { echo "ERROR: pubspec.yaml missing" >&2; exit 1; }
test -f android/app/src/main/AndroidManifest.xml || { echo "ERROR: AndroidManifest.xml missing" >&2; exit 1; }
[[ "$BUILD_MODE" == "debug" || "$BUILD_MODE" == "release" ]] || { echo "ERROR: unsupported build mode: $BUILD_MODE" >&2; exit 1; }

if [[ "$BUILD_MODE" == "release" || "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  for key in ANIO_UPLOAD_KEYSTORE_BASE64 ANIO_KEYSTORE_PASSWORD ANIO_KEY_ALIAS ANIO_KEY_PASSWORD; do
    [[ -n "$(printenv "$key" || true)" ]] || { echo "ERROR: missing release secret: $key" >&2; exit 1; }
  done
  mkdir -p android/app
  printf '%s' "$ANIO_UPLOAD_KEYSTORE_BASE64" | base64 --decode > android/app/anio-upload-key.jks
  test -s android/app/anio-upload-key.jks
  keytool -list -keystore android/app/anio-upload-key.jks -storepass "$ANIO_KEYSTORE_PASSWORD" -alias "$ANIO_KEY_ALIAS" >/dev/null
  cat > android/key.properties <<EOF
storePassword=$ANIO_KEYSTORE_PASSWORD
keyPassword=$ANIO_KEY_PASSWORD
keyAlias=$ANIO_KEY_ALIAS
storeFile=app/anio-upload-key.jks
EOF
  echo "Persistent release keystore and alias validated."
elif [[ "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  echo "ERROR: release signing is required but unavailable." >&2
  exit 1
else
  echo "DEBUG signing selected: private testing only."
fi

if [[ "${ANIO_SECURITY_HARDENING_APPLIED:-0}" != "1" && -f tool/apply_security_hardening.py ]]; then
  python3 tool/apply_security_hardening.py
fi

echo "=== Resolve dependencies and build one multi-architecture APK ==="
flutter pub get
BUILD_ARGS=(apk "--build-name=$EXPECTED_VERSION_NAME" "--build-number=$EXPECTED_VERSION_CODE" --target-platform android-arm,android-arm64,android-x64)
if [[ "$BUILD_MODE" == "release" ]]; then BUILD_ARGS+=(--release); APK_NAME="app-release.apk"; else BUILD_ARGS+=(--debug); APK_NAME="app-debug.apk"; fi
flutter build "${BUILD_ARGS[@]}"

APK_PATH="build/app/outputs/flutter-apk/$APK_NAME"
[[ -s "$APK_PATH" ]] || { echo "ERROR: expected output missing: $APK_PATH" >&2; ls -lah build/app/outputs/flutter-apk/ || true; exit 1; }

echo "=== Validate archive, ABI, metadata and signature ==="
unzip -tq "$APK_PATH"
python3 - "$APK_PATH" <<'PY'
import sys, zipfile
apk = sys.argv[1]
with zipfile.ZipFile(apk) as z:
    bad = z.testzip()
    if bad:
        raise SystemExit(f"Corrupt ZIP entry: {bad}")
    names = z.namelist()
    libs = [n for n in names if n.startswith("lib/") and n.endswith(".so")]
    abis = sorted({n.split("/")[1] for n in libs if len(n.split("/")) > 2})
required = {"arm64-v8a", "armeabi-v7a"}
missing = sorted(required - set(abis))
if missing:
    raise SystemExit("ERROR: APK is missing required phone ABIs: " + ", ".join(missing))
print("PASS: phone ABIs present: " + ", ".join(abis))
if "x86_64" not in abis:
    print("INFO: x86_64 libraries are optional for ARM-based phones.")
PY

BT_DIR="$(find "${ANDROID_HOME:?ANDROID_HOME is not set}/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
AAPT="$BT_DIR/aapt"; APKSIGNER="$BT_DIR/apksigner"; ZIPALIGN="$BT_DIR/zipalign"
for tool in "$AAPT" "$APKSIGNER" "$ZIPALIGN"; do
  [[ -x "$tool" ]] || { echo "ERROR: Android build tool missing: $tool" >&2; exit 1; }
done
"$ZIPALIGN" -c -v 4 "$APK_PATH"
"$APKSIGNER" verify --verbose "$APK_PATH"
BADGING="$("$AAPT" dump badging "$APK_PATH")"
printf '%s\n' "$BADGING"
python3 - "$BADGING" "$EXPECTED_PKG" "$EXPECTED_VERSION_NAME" "$EXPECTED_VERSION_CODE" "$EXPECTED_MIN_SDK" "$EXPECTED_TARGET_SDK" <<'PY'
import re, sys
info, pkg, name, code, min_sdk, target_sdk = sys.argv[1:]
m = re.search(r"package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']+)'", info)
if not m:
    raise SystemExit("ERROR: malformed APK package/version metadata")
actual_pkg, actual_code, actual_name = m.groups()
if (actual_pkg, actual_name, actual_code) != (pkg, name, code):
    raise SystemExit(f"ERROR: found {actual_pkg} {actual_name}+{actual_code}; expected {pkg} {name}+{code}")
mi = re.search(r"sdkVersion:'([0-9]+)'", info)
ta = re.search(r"targetSdkVersion:'([0-9]+)'", info)
if not mi or int(mi.group(1)) != int(min_sdk) or int(mi.group(1)) > 30:
    raise SystemExit(f"ERROR: minSdk mismatch/incompatible: {mi.group(1) if mi else 'missing'}")
if not ta or int(ta.group(1)) != int(target_sdk):
    raise SystemExit(f"ERROR: targetSdk mismatch: {ta.group(1) if ta else 'missing'}")
if "application-label:'ANIO'" not in info:
    raise SystemExit("ERROR: launcher label ANIO missing")
native = re.search(r"^native-code: (.+)$", info, re.MULTILINE)
if not native or "'arm64-v8a'" not in native.group(1) or "'armeabi-v7a'" not in native.group(1):
    raise SystemExit("ERROR: APK metadata must include arm64-v8a and armeabi-v7a")
print(f"PASS: {actual_pkg} {actual_name}+{actual_code}; minSdk={mi.group(1)} targetSdk={ta.group(1)}; multi-ABI={native.group(1)}")
PY
"$AAPT" dump permissions "$APK_PATH" | tee apk-permissions.txt
grep -q "uses-permission: name='android.permission.INTERNET'" apk-permissions.txt || { echo "ERROR: INTERNET permission missing" >&2; exit 1; }

if [[ "$BUILD_MODE" == "release" || "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  "$APKSIGNER" verify --print-certs "$APK_PATH" | tee apk-signature.txt
  EXPECTED_CERT="$(keytool -exportcert -alias "$ANIO_KEY_ALIAS" -keystore android/app/anio-upload-key.jks -storepass "$ANIO_KEYSTORE_PASSWORD" | sha256sum | awk '{print $1}' | tr '[:upper:]' '[:lower:]')"
  ACTUAL_CERT="$(sed -n 's/.*certificate SHA-256 digest: //p' apk-signature.txt | head -n1 | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]')"
  [[ -n "$EXPECTED_CERT" && "$EXPECTED_CERT" == "$ACTUAL_CERT" ]] || { echo "ERROR: APK certificate does not match persistent ANIO key" >&2; exit 1; }
  echo "PASS: persistent release certificate fingerprint matches."
else
  echo "PASS: debug signature verified; private testing only."
fi

FINAL_APK="build/app/outputs/flutter-apk/Anio.apk"
cp "$APK_PATH" "$FINAL_APK"
"$ZIPALIGN" -c 4 "$FINAL_APK"
"$APKSIGNER" verify --verbose "$FINAL_APK"
sha256sum "$FINAL_APK" | tee Anio.apk.sha256
ls -lh "$FINAL_APK"
echo "SUCCESS: verified multi-architecture APK: $FINAL_APK"
