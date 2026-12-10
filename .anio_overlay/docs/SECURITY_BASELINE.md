# ANIO Android security baseline

## Implemented in the Android build pipeline

- Telegram proxy secrets and the cached proxy list are stored with `flutter_secure_storage`, using Android Keystore-backed encryption.
- Proxy-source URLs are also stored in secure storage. Only HTTPS source URLs without embedded user-info are accepted.
- A one-time migration copies the old plaintext `proxies.json` cache into secure storage and deletes the plaintext file only after the encrypted copy can be read.
- A one-time migration moves the old `proxy_sources` preference into secure storage and removes the plaintext preference.
- Android app backup is disabled to prevent app-private proxy data from being copied through ordinary Android backup.
- Android cleartext HTTP traffic is disabled by manifest and Network Security Config. System certificate trust is retained; no custom trust-all certificate handler is used.
- The build runs a security audit on each Android build and fails if the required controls are absent.
- Partial release-signing secret configuration now fails closed rather than silently reverting to a debug signer.

## Data classification

Public RSS articles, public Telegram posts, themes, and ordinary display preferences are not authentication secrets. They remain in the app-private cache/preferences for offline use. Proxy credentials and proxy source URLs are the protected values.

## Release signing is a separate requirement

APK signing is not data encryption. A persistent upload keystore is required for safe in-place updates. Configure all four repository Actions secrets together:

- `ANIO_UPLOAD_KEYSTORE_BASE64`
- `ANIO_KEYSTORE_PASSWORD`
- `ANIO_KEY_ALIAS`
- `ANIO_KEY_PASSWORD`

Never commit a keystore, password, `key.properties`, API token, or private key to the repository. If all four signing secrets are absent, the current workflow skips APK packaging entirely; it does not produce a debug-signed APK. If only some secrets are configured, the workflow fails closed. A public release must not be declared ready until the persistent certificate is verified and the signed APK passes installability checks.

## Remaining verification limits

- CI can verify source policy, tests, APK structure, alignment, and the APK signer certificate.
- Actual device installation, Android Keystore availability after restore, and proxy handoff to Telegram require physical-device testing.
- This baseline is not a formal penetration test or a guarantee that every third-party RSS endpoint is trustworthy.
