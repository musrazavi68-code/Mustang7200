#!/usr/bin/env bash
set -euo pipefail

# ANIO ARM64 build + signing + APK integrity validator.
# Usage: bash tool/build_android_arm64.sh [project-directory]
PROJECT_DIR="${1:-.}"
EXPECTED_PKG="com.anio.app"
EXPECTED_VERSION_NAME="${ANIO_VERSION_NAME:-0.2.1}"
EXPECTED_VERSION_CODE="${ANIO_VERSION_CODE:-3}"
EXPECTED_MIN_SDK="${ANIO_MIN_SDK:-24}"
EXPECTED_TARGET_SDK="${ANIO_TARGET_SDK:-36}"
BUILD_MODE="${ANIO_BUILD_MODE:-debug}"
REQUIRE_RELEASE_SIGNING="${REQUIRE_RELEASE_SIGNING:-0}"

cd "$PROJECT_DIR"
for command in flutter python3 unzip sha256sum keytool; do
  command -v "$command" >/dev/null 2>&1 || {
    echo "ERROR: required command not found: $command" >&2
    exit 1
  }
done

echo "=== 1. Validate project identity and version ==="
test -f pubspec.yaml || {
  echo "ERROR: pubspec.yaml not found in $(pwd)" >&2
  exit 1
}
PUBSPEC_VERSION="$(awk '/^version:[[:space:]]*/ {print $2; exit}' pubspec.yaml || true)"
echo "pubspec version: ${PUBSPEC_VERSION:-unknown}"
echo "expected package: $EXPECTED_PKG"
echo "expected version: $EXPECTED_VERSION_NAME+$EXPECTED_VERSION_CODE"

if [[ ! -d android ]]; then
  echo "Android project is missing; generating Android platform files."
  flutter create . --platforms=android --org com.anio --project-name app
fi

if [[ "${ANIO_SECURITY_HARDENING_APPLIED:-0}" != "1" && -f tool/apply_security_hardening.py ]]; then
  echo "Applying ANIO security hardening before dependency resolution."
  python3 tool/apply_security_hardening.py
fi

MANIFEST_FILE="android/app/src/main/AndroidManifest.xml"
test -f "$MANIFEST_FILE" || {
  echo "ERROR: AndroidManifest.xml not found: $MANIFEST_FILE" >&2
  exit 1
}
grep -q 'android.permission.INTERNET' "$MANIFEST_FILE" || \
  echo "WARNING: INTERNET permission was not found in the manifest."
grep -q 'android:allowBackup="false"' "$MANIFEST_FILE" || \
  echo "WARNING: allowBackup is not explicitly false."
grep -q 'android:usesCleartextTraffic="false"' "$MANIFEST_FILE" || \
  echo "WARNING: usesCleartextTraffic is not explicitly false."

echo "=== 2. Validate persistent release signing (fail closed) ==="
KEYSTORE_PATH="android/app/anio-upload-key.jks"
KEY_PROPERTIES="android/key.properties"
if [[ "$BUILD_MODE" == "release" || "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  for secret_var in ANIO_UPLOAD_KEYSTORE_BASE64 ANIO_KEYSTORE_PASSWORD ANIO_KEY_ALIAS ANIO_KEY_PASSWORD; do
    if [[ -z "$(printenv "$secret_var" || true)" ]]; then
      echo "ERROR: required release signing variable is missing: $secret_var" >&2
      exit 1
    fi
  done

  mkdir -p android/app
  if [[ ! -s "$KEYSTORE_PATH" ]]; then
    printf '%s' "$ANIO_UPLOAD_KEYSTORE_BASE64" | base64 --decode > "$KEYSTORE_PATH"
  fi
  test -s "$KEYSTORE_PATH" || {
    echo "ERROR: release keystore is missing or empty." >&2
    exit 1
  }

  if [[ ! -s "$KEY_PROPERTIES" ]]; then
    cat > "$KEY_PROPERTIES" <<EOF
storePassword=$ANIO_KEYSTORE_PASSWORD
keyPassword=$ANIO_KEY_PASSWORD
keyAlias=$ANIO_KEY_ALIAS
storeFile=app/anio-upload-key.jks
EOF
  fi

  KEYTOOL_OUTPUT="$(keytool -list -v -keystore "$KEYSTORE_PATH" \
    -storepass "$ANIO_KEYSTORE_PASSWORD" -alias "$ANIO_KEY_ALIAS" 2>&1)" || {
      echo "ERROR: keystore/password/alias validation failed; release APK will not be built." >&2
      exit 1
    }
  grep -q 'PrivateKeyEntry' <<<"$KEYTOOL_OUTPUT" || {
    echo "ERROR: configured alias is not a PrivateKeyEntry." >&2
    exit 1
  }
  unset KEYTOOL_OUTPUT
  echo "Persistent release keystore and private-key alias validated."
elif [[ "$BUILD_MODE" != "debug" ]]; then
  echo "ERROR: unsupported ANIO_BUILD_MODE='$BUILD_MODE' (use debug or release)." >&2
  exit 1
else
  echo "DEBUG mode: Android debug signing is allowed for private testing only."
fi

echo "=== 3. Resolve dependencies and build ARM64-only APK ==="
flutter pub get
case "$BUILD_MODE" in
  release) BUILD_FLAG="--release"; APK_NAME="app-release.apk" ;;
  debug)   BUILD_FLAG="--debug";   APK_NAME="app-debug.apk" ;;
esac

flutter build apk "$BUILD_FLAG" \
  --build-name="$EXPECTED_VERSION_NAME" \
  --build-number="$EXPECTED_VERSION_CODE" \
  --target-platform android-arm64

APK_PATH="build/app/outputs/flutter-apk/$APK_NAME"
test -s "$APK_PATH" || {
  echo "ERROR: expected APK was not created: $APK_PATH" >&2
  ls -lah build/app/outputs/flutter-apk/ || true
  exit 1
}

echo "=== 4. Validate APK archive and native architecture ==="
unzip -tq "$APK_PATH"
ARM64_SO_LIST="$(unzip -Z1 "$APK_PATH" | grep -E '^lib/arm64-v8a/.*\.so$' || true)"
OTHER_SO_LIST="$(unzip -Z1 "$APK_PATH" | grep -E '^lib/(armeabi-v7a|armeabi|x86|x86_64)/.*\.so
BT_DIR="$(find "$ANDROID_HOME/build-tools" \
  -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
AAPT="$BT_DIR/aapt"
APKSIGNER="$BT_DIR/apksigner"
ZIPALIGN="$BT_DIR/zipalign"
for tool_path in "$AAPT" "$APKSIGNER" "$ZIPALIGN"; do
  test -x "$tool_path" || {
    echo "ERROR: Android build tool is missing: $tool_path" >&2
    exit 1
  }
done

"$ZIPALIGN" -c -v 4 "$APK_PATH"
"$APKSIGNER" verify --verbose "$APK_PATH"
BADGING="$("$AAPT" dump badging "$APK_PATH")"
printf '%s\n' "$BADGING"

python3 - "$BADGING" "$EXPECTED_PKG" "$EXPECTED_VERSION_NAME" "$EXPECTED_VERSION_CODE" \
  "$EXPECTED_MIN_SDK" "$EXPECTED_TARGET_SDK" <<'PY'
import re
import sys

info, expected_pkg, expected_name, expected_code, expected_min, expected_target = sys.argv[1:]
match = re.search(r"package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']+)'", info)
if not match:
    raise SystemExit("ERROR: APK package/version metadata is missing or malformed.")
package, code, name = match.groups()
if package != expected_pkg:
    raise SystemExit(f"ERROR: package ID mismatch: {package} != {expected_pkg}")
if name != expected_name or code != expected_code:
    raise SystemExit(
        f"ERROR: version mismatch: found {name}+{code}; "
        f"expected {expected_name}+{expected_code}"
    )
min_match = re.search(r"sdkVersion:'([0-9]+)'", info)
target_match = re.search(r"targetSdkVersion:'([0-9]+)'", info)
if not min_match or int(min_match.group(1)) > 30:
    raise SystemExit("ERROR: APK minSdk is missing or incompatible with Android 11 (API 30).")
if int(min_match.group(1)) != int(expected_min):
    raise SystemExit(
        f"ERROR: minSdk mismatch: {min_match.group(1)} != expected {expected_min}"
    )
if not target_match or int(target_match.group(1)) != int(expected_target):
    actual = target_match.group(1) if target_match else "missing"
    raise SystemExit(f"ERROR: targetSdk mismatch: {actual} != expected {expected_target}")
if "application-label:'ANIO'" not in info:
    raise SystemExit("ERROR: ANIO launcher label is missing.")
native_match = re.search(r"^native-code: (.+)$", info, re.MULTILINE)
if not native_match or "'arm64-v8a'" not in native_match.group(1):
    raise SystemExit("ERROR: APK metadata does not declare arm64-v8a.")
print(
    f"PASS: package={package}, version={name}+{code}, "
    f"minSdk={min_match.group(1)}, targetSdk={target_match.group(1)}, "
    "label=ANIO, ABI=arm64-v8a"
)
PY

"$AAPT" dump permissions "$APK_PATH" | tee apk-permissions.txt
grep -q "uses-permission: name='android.permission.INTERNET'" apk-permissions.txt || {
  echo "ERROR: INTERNET permission is missing from the built APK." >&2
  exit 1
}

if [[ "$BUILD_MODE" == "release" || "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  "$APKSIGNER" verify --print-certs "$APK_PATH" | tee apk-signature.txt
  EXPECTED_CERT="$(keytool -exportcert -alias "$ANIO_KEY_ALIAS" \
    -keystore "$KEYSTORE_PATH" -storepass "$ANIO_KEYSTORE_PASSWORD" | sha256sum | awk '{print $1}')"
  ACTUAL_CERT="$(sed -n 's/.*certificate SHA-256 digest: //p' apk-signature.txt | \
    head -n 1 | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]')"
  EXPECTED_CERT="$(printf '%s' "$EXPECTED_CERT" | tr '[:upper:]' '[:lower:]')"
  [[ -n "$EXPECTED_CERT" && "$EXPECTED_CERT" == "$ACTUAL_CERT" ]] || {
    echo "ERROR: APK signer fingerprint does not match the persistent ANIO upload key." >&2
    exit 1
  }
  echo "Persistent release certificate fingerprint matches."
else
  echo "DEBUG signing verified; this build is for private testing, not public release."
fi

echo "=== 5. Publish verified ARM64 APK ==="
FINAL_APK="build/app/outputs/flutter-apk/Anio.apk"
cp "$APK_PATH" "$FINAL_APK"
"$ZIPALIGN" -c 4 "$FINAL_APK"
"$APKSIGNER" verify --verbose "$FINAL_APK"
sha256sum "$FINAL_APK" | tee Anio.apk.sha256
ls -lh "$FINAL_APK"
echo "Completed: $FINAL_APK"
 || true)"
if [[ -z "$ARM64_SO_LIST" ]]; then
  echo "ERROR: no ARM64 native libraries were found in the APK." >&2
  exit 1
fi
echo "ARM64 native libraries (required for Samsung A50):"
printf '%s\n' "$ARM64_SO_LIST"
if [[ -n "$OTHER_SO_LIST" ]]; then
  echo "Additional ABI libraries are present; this is valid for an installable multi-ABI APK:"
  printf '%s\n' "$OTHER_SO_LIST"
fi

BT_DIR="$(find "$ANDROID_HOME/build-tools" \
  -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
AAPT="$BT_DIR/aapt"
APKSIGNER="$BT_DIR/apksigner"
ZIPALIGN="$BT_DIR/zipalign"
for tool_path in "$AAPT" "$APKSIGNER" "$ZIPALIGN"; do
  test -x "$tool_path" || {
    echo "ERROR: Android build tool is missing: $tool_path" >&2
    exit 1
  }
done

"$ZIPALIGN" -c -v 4 "$APK_PATH"
"$APKSIGNER" verify --verbose "$APK_PATH"
BADGING="$("$AAPT" dump badging "$APK_PATH")"
printf '%s\n' "$BADGING"

python3 - "$BADGING" "$EXPECTED_PKG" "$EXPECTED_VERSION_NAME" "$EXPECTED_VERSION_CODE" \
  "$EXPECTED_MIN_SDK" "$EXPECTED_TARGET_SDK" <<'PY'
import re
import sys

info, expected_pkg, expected_name, expected_code, expected_min, expected_target = sys.argv[1:]
match = re.search(r"package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']+)'", info)
if not match:
    raise SystemExit("ERROR: APK package/version metadata is missing or malformed.")
package, code, name = match.groups()
if package != expected_pkg:
    raise SystemExit(f"ERROR: package ID mismatch: {package} != {expected_pkg}")
if name != expected_name or code != expected_code:
    raise SystemExit(
        f"ERROR: version mismatch: found {name}+{code}; "
        f"expected {expected_name}+{expected_code}"
    )
min_match = re.search(r"sdkVersion:'([0-9]+)'", info)
target_match = re.search(r"targetSdkVersion:'([0-9]+)'", info)
if not min_match or int(min_match.group(1)) > 30:
    raise SystemExit("ERROR: APK minSdk is missing or incompatible with Android 11 (API 30).")
if int(min_match.group(1)) != int(expected_min):
    raise SystemExit(
        f"ERROR: minSdk mismatch: {min_match.group(1)} != expected {expected_min}"
    )
if not target_match or int(target_match.group(1)) != int(expected_target):
    actual = target_match.group(1) if target_match else "missing"
    raise SystemExit(f"ERROR: targetSdk mismatch: {actual} != expected {expected_target}")
if "application-label:'ANIO'" not in info:
    raise SystemExit("ERROR: ANIO launcher label is missing.")
if "native-code: 'arm64-v8a'" not in info:
    raise SystemExit("ERROR: APK metadata does not declare arm64-v8a.")
print(
    f"PASS: package={package}, version={name}+{code}, "
    f"minSdk={min_match.group(1)}, targetSdk={target_match.group(1)}, "
    "label=ANIO, ABI=arm64-v8a"
)
PY

"$AAPT" dump permissions "$APK_PATH" | tee apk-permissions.txt
grep -q "uses-permission: name='android.permission.INTERNET'" apk-permissions.txt || {
  echo "ERROR: INTERNET permission is missing from the built APK." >&2
  exit 1
}

if [[ "$BUILD_MODE" == "release" || "$REQUIRE_RELEASE_SIGNING" == "1" ]]; then
  "$APKSIGNER" verify --print-certs "$APK_PATH" | tee apk-signature.txt
  EXPECTED_CERT="$(keytool -exportcert -alias "$ANIO_KEY_ALIAS" \
    -keystore "$KEYSTORE_PATH" -storepass "$ANIO_KEYSTORE_PASSWORD" | sha256sum | awk '{print $1}')"
  ACTUAL_CERT="$(sed -n 's/.*certificate SHA-256 digest: //p' apk-signature.txt | \
    head -n 1 | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]')"
  EXPECTED_CERT="$(printf '%s' "$EXPECTED_CERT" | tr '[:upper:]' '[:lower:]')"
  [[ -n "$EXPECTED_CERT" && "$EXPECTED_CERT" == "$ACTUAL_CERT" ]] || {
    echo "ERROR: APK signer fingerprint does not match the persistent ANIO upload key." >&2
    exit 1
  }
  echo "Persistent release certificate fingerprint matches."
else
  echo "DEBUG signing verified; this build is for private testing, not public release."
fi

echo "=== 5. Publish verified ARM64 APK ==="
FINAL_APK="build/app/outputs/flutter-apk/Anio.apk"
cp "$APK_PATH" "$FINAL_APK"
"$ZIPALIGN" -c 4 "$FINAL_APK"
"$APKSIGNER" verify --verbose "$FINAL_APK"
sha256sum "$FINAL_APK" | tee Anio.apk.sha256
ls -lh "$FINAL_APK"
echo "Completed: $FINAL_APK"
