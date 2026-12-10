# ANIO Android release signing setup

This guide configures the one permanent Android upload key used for every future ANIO update.

## Important: create the key once

- Generate one keystore and keep it for the lifetime of this Android application.
- Never regenerate it for a routine release. Replacing it can prevent existing installations from accepting updates.
- Keep two encrypted offline backups of the `anio-upload-key.jks` file.
- Store both passwords in a password manager. Never commit the keystore or passwords to Git.
- If ANIO is enrolled in Google Play App Signing, use the upload key registered with that Play Console app. Do not substitute a new key.

## 1. Generate the permanent keystore

Install a JDK (Java 17 or newer) on a trusted computer, or in Termux on Android install an OpenJDK package that provides `keytool`.

Run once in a private folder:

```sh
keytool -genkeypair -v \
  -keystore anio-upload-key.jks \
  -alias anio-upload \
  -keyalg RSA -keysize 4096 -validity 10000
```

Use a strong store password and a strong key password. You may use the same strong password for both, but record both values separately. Keep the alias exactly `anio-upload`. Do not upload the keystore to GitHub as a normal repository file.

## 2. Encode the keystore for GitHub Actions

Linux / macOS / Termux:

```sh
base64 -w 0 anio-upload-key.jks
```

If your base64 command does not support `-w`:

```sh
base64 anio-upload-key.jks | tr -d '\\r\\n'
```

Copy the complete single-line output directly into the GitHub secret field. Do not paste it into ChatGPT, an issue, a commit, or a workflow log. The Base64 text is the private signing key in an encoded form, not a public value.

## 3. Add exactly these four Actions secrets

Open the repository's **Settings → Secrets and variables → Actions → New repository secret**:

https://github.com/musrazavi68-code/Mustang7200/settings/secrets/actions

Create these names exactly:

| Secret name | Value |
|---|---|
| `ANIO_UPLOAD_KEYSTORE_BASE64` | The complete Base64 output from step 2 |
| `ANIO_KEYSTORE_PASSWORD` | The keystore store password |
| `ANIO_KEY_ALIAS` | `anio-upload` |
| `ANIO_KEY_PASSWORD` | The private key password |

Do not send any of these values in chat. Configure all four together. A partial configuration intentionally fails closed.

## 4. Trigger and verify a release

**This section is not needed for the current private testing phase.** The workflow defaults to a DEBUG-signed APK when `build_mode=debug` is selected. Do not create or register a keystore just to install and test the app. A debug APK is not for public distribution and may not update an app installed with a different signing certificate.

Only when you decide to publish ANIO, after saving all four secrets, open:

https://github.com/musrazavi68-code/Mustang7200/actions

Run **Build ANIO Android APK** on branch `anio-redesign-phase-1` using **Run workflow**, choose `build_mode=release`, and start the workflow. For private testing, leave the mode as `debug` and do not configure signing secrets.

The workflow now validates the keystore, store password, alias, and private-key entry before enabling release packaging. It then builds a release APK, checks ZIP alignment and the APK certificate against the permanent keystore, and verifies the ANIO package identity and required Android metadata.

A successful test-only run is not an APK release. The release is complete only when the run uploads the artifact named **Anio.apk** and the signer-certificate verification passes.

## 5. Updating the app later

Always sign every future update with this same keystore and alias. Increment Android `versionCode` for each update. Never replace the key merely because a password or file was misplaced; restore the encrypted backup and recover the saved passwords first.

## Current repository state

The workflow defaults to a DEBUG-signed internal-test APK and does not read or require release secrets in debug mode. Release mode requires all four secrets, validates the keystore, and refuses to fall back to debug signing. Do not configure release signing until publication is intended. Repository Actions secrets are not readable through the source-code API, so their presence must be confirmed by a workflow run; do not infer configuration from a successful analysis/test job.
