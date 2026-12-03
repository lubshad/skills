---
name: flutter-android-release
description: Use when configuring or explaining Flutter Play Store releases, Fastlane, appbundles, Android signing, or release workflows.
---

# Flutter Android Release

Read `flutter-utilities.md`, `flutter-linting.md`, and `github-actions-deployment.md`. New Flutter Utils apps also need `flutter-app-release-gates.md` (startup/resume gates, tests, operator setup); uploading an unpublished release does not authorize forced updates.

## Build and upload

Root executable `playstorerelease.sh` uses `#!/bin/bash`, `set -e`, `flutter clean`, `flutter pub get`, and `flutter build appbundle --release -t lib/main_prod.dart`, then `cd android` and `fastlane release`. Play uploads use `.aab`, not APKs.

Keep Fastlane in `android/fastlane/`. `Fastfile` defaults to `release`, uses `upload_to_play_store`, typically `../build/app/outputs/bundle/release/app-release.aab`, and `skip_upload_screenshots: true` unless explicit UI-test uploads exist. `Appfile` declares package and local JSON key path (for example `fastlane/playstore-credentials.json`). Templates: `reference/playstorerelease.sh`, `reference/Fastfile`, `reference/Appfile`, `reference/android_production_release.yml`.

Production Actions runs on `production`: checkout v4, Java 17 Zulu/setup-java v4, stable Flutter/flutter-action v2, Ruby 3.2/setup-ruby v1, credential injection, release script.

## Environments

New development deployments default to the Google Play **Closed testing** track `alpha`, using the Fastlane lane `closedtest`. Verify that `alpha` is the intended closed track in Play Console before uploading. Use a different track ID only for an explicitly documented per-app exception. If the intended track is unavailable, stop; do not fall back to `internal` or `production`. Use `main_dev.dart` when the app has separate entrypoints; production stays `main_prod.dart`/`production`. Same-package tracks share signing, workflow concurrency, and strictly increasing version codes across all uploads. Tell testers that a same-package test build can replace their installed app and uses the development configuration.

NCMS mobile's Android closed-testing workflow uses the latest-run policy in `github-actions-deployment.md`: a new run cancels the older run in the same group. Xcode Cloud has separate workflow settings.

Xealth Employee/Admin use `./deploy` → `development`/`development-backup`, `--prod` → `production`/`production-backup`. `playstorerelease.sh development` selects `internaltest` lane (track `internal`); no argument remains production. No `internaltest` branch/flag. Employee development uses guarded ref/environment; production app ID stays unchanged. Admin development Android coexists with web, preserves production and legacy `release` behavior, and reuses `XEALTH_ADMIN_PLAY_CREDENTIALS_JSON` and signing identity. Employee secrets: `XEALTH_EMPLOYEE_ANDROID_KEYSTORE_BASE64`, `XEALTH_EMPLOYEE_ANDROID_KEY_PROPERTIES`, `XEALTH_EMPLOYEE_PLAY_CREDENTIALS_JSON`.

## Sign the app

Use the [Flutter Android signing guide](https://docs.flutter.dev/deployment/android#sign-the-app) when setting up signing. The upload key signs local builds and Play uploads; with Play App Signing, Play signs the APKs it distributes with the app signing key.

1. Reuse the app's existing upload keystore. Copy it to `android/app/upload-keystore.jks` without overwriting an existing file; if it is already there, use it in place. If Play has a registered upload certificate but the key is missing, recover it or coordinate an approved Play upload-key reset. Create a key only with approval and after confirming there is no existing upload key to preserve. From the app repo root on macOS/Linux or Windows PowerShell, run:

   ```sh
   keytool -genkeypair -v -keystore android/app/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

   Enter passwords at the prompts, not in command arguments. If `keytool` is missing from PATH, use the JDK path reported by `flutter doctor -v`.

2. During signing setup, create a local `android/key.properties` if it is missing. First verify that Git ignores the path, then write the template below with mode `0600`. Leave credentials blank if the operator has not supplied them; never guess or copy them from another app. Preserve any existing file unless the operator explicitly requests changes. Have the operator fill in the passwords and actual keystore alias locally before building:

   ```properties
   storeFile=upload-keystore.jks
   storePassword=
   keyAlias=
   keyPassword=
   ```

3. In `android/app/build.gradle.kts` (or `build.gradle`), load `rootProject.file("key.properties")` and resolve `storeFile` with the app module's `file(...)`. Set the keystore path, alias, and passwords on one signing config and assign it to **both `debug` and `release`** build types. Fail with a clear error if a signed build lacks the required files or values; never fall back to the default debug key. Debug build jobs now need the same signing files. APKs signed with the previous debug key or Play's separate app signing key cannot update in place to an APK signed with the upload key.

## Signing policy

Default: inject the keystore, `key.properties`, and service-account JSON from secrets; normalize CI-relative paths and clean up even on failure. Keep these rules in `android/.gitignore`:

```gitignore
key.properties
**/*.keystore
**/*.jks
fastlane/playstore-credentials.json
```

### Reuse already tracked signing files

For any private app, use this workflow only when the user explicitly approves using both existing tracked signing files. Verify repository visibility and that `android/key.properties` and `android/app/upload-keystore.jks` are tracked on the release ref. Warn that repo and history readers can copy the key and passwords. If either file is missing or untracked, use the default secret-based workflow; do not force-add it or relax ignore rules.

Validate both files before building. Use `storeFile=upload-keystore.jks` relative to `android/app`, require upload signing, and never fall back to a debug key for store builds. Do not require keystore or key-properties secrets in this mode. Read the Play service-account JSON from the matching GitHub environment secret only at upload time. Delete only the temporary JSON; leave both tracked signing files intact. Keep all four ignore rules unchanged.

NCMS mobile (`flutter_apps/ncms_mobile`) uses this mode for development closed testing, with `NCMS_PLAY_SERVICE_ACCOUNT_JSON` in the GitHub `development` environment.

Never print credentials. Tracked credentials need separately coordinated rotation/history cleanup; ignore rules do not remove them.

### Existing exception for adding signing files

The reuse workflow does not authorize committing new signing credentials. Only the existing Masar exception permits adding the two signing files after explicit user acceptance of exposure. The Play service-account JSON is the only Android deployment secret in GitHub Actions:

- Masar mobile (`flutter_apps/masar_mobile_app`): `PLAYSTORE_SERVICE_ACCOUNT_JSON`.

Follow the same build, upload, and cleanup rules as for already tracked files. Preserve the existing signing identity; do not create or rotate a key without approval and Play compatibility checks.

For an approved private repo, adjust the applicable `.gitignore` rules so Git can track the two exact signing paths. Remove rules that ignore only those files, or add path-specific exceptions after broader rules such as `*.jks`. Keep broader ignores for other signing files and keep the Play JSON ignored. Verify the exact paths with `git check-ignore --no-index`, then add and commit only the two approved signing files and the related configuration. Public repos must keep signing credentials out of Git.

## Verification

Build the debug APK and release AAB. Verify the APK with `apksigner verify --print-certs` and the AAB with `jarsigner -verify` and `keytool -printcert -jarfile`. Confirm the SHA-256 fingerprints match each other and the Play Console **upload** certificate, not the app signing certificate. Check selected signing policy, workflow secret names, ignored JSON, and keystore/password/alias compatibility without printing secrets. Preserve unrelated work.
