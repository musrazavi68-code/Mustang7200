# Android installation compatibility — ANIO

## Verified comparison baseline

The earlier Android artifact from workflow run 44563371319 (2026-11-19) was downloaded and inspected directly from its APK. It used:

- Package ID: `com.mustang720.mustang720`
- Display label: `mustang720`
- Version name/code: `0.1.0` / `1`
- Minimum SDK: 24
- Target SDK: 36
- Requested install permissions: Internet only, plus the AndroidX-generated signature-scoped dynamic receiver permission.
- ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`

The ANIO APK from run 48589049228 was also inspected directly. It had the same minimum/target SDK and the same permission profile, but its package ID is `com.anio.app` and its label is `ANIO`.

## Why Android treats the new APK differently

The package IDs differ, so Android regards ANIO as a separate application rather than an in-place update of the old Mustang720 installation. The APK signing certificates also differ:

- Earlier APK certificate SHA-256: `b9685771ad31ea1b64519ae0a15fe9c207391bddaa41262682b90975fe024f59`
- Earlier ANIO APK certificate SHA-256: `b486a03a9a66817130b642c040cd4f39ae6d552faa997ee4b417e770e99eac72`

Both APKs use an Android debug certificate. The previous ephemeral debug private key is not recoverable from the APK, so it cannot be reused to sign an update. An update over the old app would require both the same application ID and the original signing key. Neither condition is met by the ANIO rebrand build. Do not uninstall the old app unless the user has decided that its local data can be discarded.

## Improvements carried into the next ANIO build

- Keep the minimal legacy permission profile: Internet only; fail CI if any additional requested permission appears (other than AndroidX's signature-scoped generated permission).
- Keep `minSdk 24` and `targetSdk 36`.
- Keep ARM64, ARMv7, and x86_64 native libraries.
- Increment ANIO to version `0.2.0`, versionCode `2`.
- Keep package ID `com.anio.app` and display label `ANIO` stable for future ANIO updates.
- Verify package, version, SDK levels, permission allowlist, APK signature, ZIP alignment, and ABI presence before publishing the artifact.

## Important release-signing requirement

The current CI APK is debug-signed for test installation. For durable in-place updates of ANIO 0.2.0 and later, configure one persistent release keystore and keep its password/alias in protected GitHub Actions secrets. Every future release must be signed with that same private key. Rotating the signing key or switching between debug keys will block Android updates even if the package ID is unchanged.

The user's browser/file-manager permission to install apps from unknown sources is an Android device setting, not an APK runtime permission. The app cannot silently grant or bypass that device-level permission.
