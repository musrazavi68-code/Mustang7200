# ANIO Android signing and upgrade compatibility

## Package identity

ANIO currently uses:
- Application ID: `com.anio.app`
- Display name: `ANIO`
- APK filename: `ANIO.apk`

The November 19, 2026 legacy APK used `com.mustang720.mustang720`. Android treats that as a different application. Keeping `com.anio.app` allows the legacy app and ANIO to coexist; it does not migrate the legacy app's private data.

## Why a persistent signing key is required

The November 19 legacy APK and the December 10 ANIO APK were both signed with runner-generated Android debug keys. Their certificate SHA-256 fingerprints differ. GitHub-hosted runners do not preserve their generated debug keystore between runs, so a later APK may have a different signer and Android can reject it as an in-place update.

The workflow now supports a persistent release/upload keystore via repository Actions secrets. Never commit the keystore or `key.properties` to Git.

## Required GitHub Actions repository secrets

Configure all four secrets together under Settings → Secrets and variables → Actions → New repository secret:

- `ANIO_UPLOAD_KEYSTORE_BASE64`: base64 text of the JKS file provided separately to the repository owner.
- `ANIO_KEYSTORE_PASSWORD`: keystore password.
- `ANIO_KEY_ALIAS`: `anio-upload`.
- `ANIO_KEY_PASSWORD`: private-key password.

The workflow decodes the keystore only on the runner, writes a temporary `android/key.properties`, signs the APK with the persistent key, and excludes `key.properties` and `*.jks` from the source audit artifact. If any required secret is absent, the Release workflow stops before APK creation. Gradle also rejects a missing release keystore; it never falls back to a debug key. Partial secret configuration fails closed.

## Legacy installation note

The old legacy package ID and old debug certificate cannot be reused for a safe in-place update unless the original private signing key is recovered. The old APK artifact does not contain that private key. Do not uninstall the legacy app until any local data that matters has been backed up. With the current `com.anio.app` identity, ANIO installs alongside the old app as a separate application.
