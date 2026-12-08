# DeduzAí — Release Guide (Android & iOS)

This guide documents the end-to-end process for validating, building, signing,
and publishing `prod` (`lib/main_prod.dart`) releases of **DeduzAí** to Google
Play Store and Apple App Store / TestFlight.

## 1. Release Identifiers & Targets

| Platform | Target / Scope | Identifier / Value | Source |
| :--- | :--- | :--- | :--- |
| Both | Production entrypoint | `lib/main_prod.dart` | `lib/main_prod.dart` |
| Both | App version (`MAJOR.MINOR.PATCH+BUILD`) | `version: 1.0.0+1` | `pubspec.yaml` |
| Android | Application ID / Namespace | `br.com.skillo.deduzai` | `android/app/build.gradle.kts` |
| Android | Release artifact | `build/app/outputs/bundle/release/app-release.aab` | `.github/workflows/deploy_android.yml` |
| iOS | Main app bundle ID (`Runner`) | `br.com.skillo.deduzai` | `ios/Runner.xcodeproj/project.pbxproj` |
| iOS | Share Extension bundle ID (`ShareExtension`) | `br.com.skillo.deduzai.ShareExtension` | `ios/Runner.xcodeproj/project.pbxproj` |
| iOS | Shared App Group | `group.br.com.skillo.deduzai` | `ios/Runner/Runner.entitlements`, `ios/ShareExtension/ShareExtension.entitlements` |
| iOS | Minimum deployment target | iOS `15.5` | `ios/Podfile`, `ios/Runner.xcodeproj/project.pbxproj` |
| iOS | Export compliance (`ITSAppUsesNonExemptEncryption`) | `false` | `ios/Runner/Info.plist` |

## 2. Versioning

1. Update `version` in `pubspec.yaml` using semantic versioning
   (`MAJOR.MINOR.PATCH+BUILD`, e.g. `1.0.0+1`).
2. **Android CI build number**: `.github/workflows/deploy_android.yml` passes
   `--build-number=${{ github.run_number }}` to `flutter build appbundle`, so
   `versionCode` auto-increments on every CI run on `main`.
3. **iOS build number**: Both `ios/Runner/Info.plist` and
   `ios/ShareExtension/Info.plist` inherit `$(FLUTTER_BUILD_NAME)` and
   `$(FLUTTER_BUILD_NUMBER)` from `pubspec.yaml` (or CLI `--build-name` /
   `--build-number` overrides). Ensure both `Runner` and `ShareExtension`
   report the exact same version and build number in the archive before
   uploading to App Store Connect.

## 3. Pre-Release Quality Gate

Run the exact verification sequence enforced by `.github/workflows/ci.yml`
before tagging or building a release:

```sh
# 1. Install Dart/Flutter dependencies
flutter pub get

# 2. Regenerate Drift, Riverpod, and Freezed code
dart run build_runner build --delete-conflicting-outputs

# 3. Confirm generated files (*.g.dart, *.freezed.dart) are up to date
git status --porcelain -- '*.g.dart' '*.freezed.dart'

# 4. Run static analysis (must have zero errors and zero warnings)
flutter analyze --no-fatal-infos

# 5. Run the full automated test suite
flutter test
```

Optionally run `flutter test --coverage` to generate `coverage/lcov.info`,
matching `.github/workflows/ci.yml`.

## 4. Android Release Process (Google Play)

### 4.1 Automated Internal Track Upload (`deploy_android.yml`)

Pushing or merging to `main` automatically triggers
`.github/workflows/deploy_android.yml`:

1. Runs the `verify` job (`.github/workflows/ci.yml`).
2. Sets up Java 17 (Temurin) and Flutter stable, restores caches, runs
   `flutter pub get` and `dart run build_runner build --delete-conflicting-outputs`.
3. Decodes the upload keystore and creates signing files on the runner:
   - `android/upload-keystore.jks` from `KEYSTORE_BASE64`
   - `android/key.properties` from `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, and
     `KEY_ALIAS`
4. Builds the minified release Android App Bundle (`isMinifyEnabled = true`
   with `android/app/proguard-rules.pro`):
   ```sh
   flutter build appbundle \
     --target lib/main_prod.dart \
     --release \
     --build-number=<build_number>
   ```
5. Uploads `build/app/outputs/bundle/release/app-release.aab` to the Play Store
   `internal` track for package `br.com.skillo.deduzai` using
   `PLAY_STORE_JSON_KEY`.

**Required GitHub Actions Secrets:**

- `KEYSTORE_BASE64` — base64-encoded upload keystore (`.jks`)
- `KEYSTORE_PASSWORD` — keystore password
- `KEY_PASSWORD` — signing key password
- `KEY_ALIAS` — signing key alias
- `PLAY_STORE_JSON_KEY` — Google Play Console service account JSON key

### 4.2 Local Signed Release Build (Optional / Emergency)

Never commit `android/key.properties` or `android/upload-keystore.jks`. To
build a signed AAB locally:

1. Place `upload-keystore.jks` under `android/` and configure
   `android/key.properties` (loaded by `android/app/build.gradle.kts`):
   ```properties
   storePassword=<keystore_password>
   keyPassword=<key_password>
   keyAlias=<key_alias>
   storeFile=upload-keystore.jks
   ```
2. Run:
   ```sh
   flutter build appbundle --target lib/main_prod.dart --release
   ```
3. Verify the generated artifact at
   `build/app/outputs/bundle/release/app-release.aab`.

### 4.3 Google Play Console Track Promotion

1. Open Google Play Console -> **DeduzAí** (`br.com.skillo.deduzai`) ->
   **Testing -> Internal testing**.
2. Confirm the uploaded release version name (`1.0.0`) and `versionCode` match
   the workflow run from `main`.
3. Install the internal build on a physical Android device and complete the
   smoke test checklist in Section 6.
4. Promote the verified build (`Internal testing` -> `Closed testing` /
   `Open testing` -> `Production`), attach Portuguese (pt-BR) release notes,
   and submit for Play review.

## 5. iOS Release Process (Xcode Archive -> TestFlight -> App Store Connect)

iOS release signing and uploads are performed from macOS with Xcode until a
dedicated macOS CI signing pipeline is introduced.

### 5.1 Prerequisites

- macOS with Xcode installed and signed into the Apple Developer account
  owning team `6Y632JQTY5`.
- Flutter stable SDK and CocoaPods installed.
- App Store Connect record created for `br.com.skillo.deduzai`.

### 5.2 App IDs, App Group & Provisioning

Both targets share the App Group container used by the Share Extension receipt
intake flow (see `ios/ShareExtension/README.md`):

1. In Apple Developer Portal (**Certificates, Identifiers & Profiles**):
   - Register App Group: `group.br.com.skillo.deduzai`.
   - Register explicit App ID: `br.com.skillo.deduzai` with **App Groups**
     enabled and assigned to `group.br.com.skillo.deduzai`.
   - Register explicit App ID: `br.com.skillo.deduzai.ShareExtension` with
     **App Groups** enabled and assigned to `group.br.com.skillo.deduzai`.
2. Confirm entitlements files match on both targets:
   - `ios/Runner/Runner.entitlements` -> `group.br.com.skillo.deduzai`
   - `ios/ShareExtension/ShareExtension.entitlements` ->
     `group.br.com.skillo.deduzai`
3. Confirm `ios/Runner/PrivacyInfo.xcprivacy` is included in the `Runner`
   target and `ITSAppUsesNonExemptEncryption` is set to `false` in
   `ios/Runner/Info.plist`.
4. Open `ios/Runner.xcworkspace` in Xcode and verify **Signing & Capabilities**
   for both **Runner** and **ShareExtension** (`Release` configuration):
   - Correct Signing Team selected (`6Y632JQTY5`).
   - Provisioning profiles include App Group `group.br.com.skillo.deduzai`.
   - `Runner` embeds `ShareExtension.appex` under **Frameworks, Libraries, and
     Embedded Content** / **Embed Foundation Extensions**.

### 5.3 Prepare Flutter Production Build & CocoaPods

Run from the repository root so `ios/Flutter/Generated.xcconfig` points to
`lib/main_prod.dart` and the release version from `pubspec.yaml`:

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter build ios --target lib/main_prod.dart --release --no-codesign
cd ios && pod install && cd ..
```

> **Note:** To increment the iOS build number without modifying `pubspec.yaml`
> mid-release, pass `--build-number=<N>` to `flutter build ios` (or bump the
> `+N` suffix in `pubspec.yaml` and commit it so git history stays aligned).

### 5.4 Archive & Upload to TestFlight / App Store Connect

1. Open the workspace (never `.xcodeproj`):
   ```sh
   open ios/Runner.xcworkspace
   ```
2. Select scheme **Runner** and destination **Any iOS Device (arm64)**.
3. Confirm in **Runner -> General** and **ShareExtension -> General** that
   **Version** (`1.0.0`) and **Build** match identically.
4. Click **Product -> Archive**.
5. Once Xcode Organizer opens, select the new archive and click
   **Validate App** to catch signing, entitlement, or privacy manifest issues
   early.
6. Click **Distribute App -> App Store Connect -> Upload**, keeping symbols
   upload enabled.
7. Wait for App Store Connect processing, verify the build appears under
   **TestFlight**, and install on a physical iPhone to complete Section 6.
8. In App Store Connect -> **App Store -> iOS App**, select the tested
   TestFlight build, complete metadata/screenshots/review notes, and click
   **Add for Review**.

## 6. Final Store Submission Checklist

### Automated Quality & Versioning
- [ ] `pubspec.yaml` declares the target release version (e.g. `1.0.0+1`)
- [ ] `flutter pub get` and `dart run build_runner build --delete-conflicting-outputs` leave no uncommitted generated diffs
- [ ] `flutter analyze --no-fatal-infos` passes with zero errors and zero warnings
- [ ] `flutter test` passes 100%

### On-Device Smoke Tests (Android & iOS Physical Devices)
- [ ] Fresh install onboarding completes cleanly and opens on the expenses flow
- [ ] Camera, photo gallery, and PDF receipt import + on-device OCR work
- [ ] iOS Share Extension (`br.com.skillo.deduzai.ShareExtension`) hands off a shared PDF/image through `group.br.com.skillo.deduzai` into DeduzAí
- [ ] Android share intent hands off a shared PDF/image into DeduzAí
- [ ] Biometric lock (Face ID / Touch ID / Android Biometrics) locks and unlocks as configured
- [ ] Local `.zip` backup creation displays the unencrypted archive privacy notice, exports cleanly, and restores cleanly
- [ ] Annual IR summary & CSV/PDF export work with realistic sample data
- [ ] Scheduled reminders and Settings version footer display `1.0.0` with accurate Brazilian IRPF copy

### Store Metadata & Compliance
- [ ] App Store Connect & Google Play store listings, pt-BR descriptions, screenshots, and release notes are up to date
- [ ] Privacy disclosures and permission usage strings (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSFaceIDUsageDescription` in `ios/Runner/Info.plist`) match app behavior
- [ ] `ios/Runner/PrivacyInfo.xcprivacy` and `ITSAppUsesNonExemptEncryption = false` verified
- [ ] Release git tag created after merge to `main` (e.g. `git tag v1.0.0`)

### Play Store Data Safety & Hybrid Firebase Compliance (`accountant-hybrid-sync`)
- [ ] Google Play Console **Data Safety** answers match `docs/PLAY_STORE_DATA_SAFETY.md` (conditional cloud collection only when linked to an accountant, HTTPS/TLS encryption in transit to `southamerica-east1`, zero third-party ad/analytics sharing)
- [ ] Google Play Console **Delete account URL** points to `https://deduzai.app/support.html#exclusao-conta-nuvem` (`docs/site/support.html`) and matches the in-app `Excluir conta na nuvem` flow
- [ ] `ios/Runner/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, conditional `NSPrivacyCollectedDataTypes` entries) matches `docs/PLAY_STORE_DATA_SAFETY.md` and App Store Connect **App Privacy** declarations
- [ ] `docs/site/privacy.html` and `docs/site/support.html` match `PrivacyPolicyScreen` (Firebase `southamerica-east1`, LGPD sensitive health data, `Controlador`/`Operador`, `Desconectar contador`, `Excluir conta na nuvem`)
- [ ] Compliance audit test (`test/core/compliance/store_and_privacy_compliance_test.dart`) passes confirming zero external payment URLs, pricing tables, or upgrade CTAs in `lib/`
