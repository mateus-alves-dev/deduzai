# Proposal

## Why

DeduzAí was originally built for personal use and currently carries Android permissions, iOS project settings, and missing platform declarations that cause Google Play Store and Apple App Store review rejections or silent runtime failures in release builds. Resolving these platform compliance gaps now is required before publishing the app publicly to both stores.

## What Changes

- Remove restricted and unnecessary Android permissions (`READ_MEDIA_IMAGES` and `SCHEDULE_EXACT_ALARM`) from the main `AndroidManifest.xml`, relying on the Android Photo Picker and the existing `AndroidScheduleMode.inexactAllowWhileIdle` scheduling.
- Declare `android.permission.INTERNET` in the main `AndroidManifest.xml` so BrasilAPI CNPJ lookup works in release builds (previously only available via the debug manifest).
- Explicitly set `android:allowBackup="false"` on the Android `<application>` element so Android Auto Backup does not upload local SQLite data without receipt files or contradict local-only privacy guarantees.
- Align iOS `PRODUCT_BUNDLE_IDENTIFIER` for `Runner` (`br.com.skillo.deduzai`), `ShareExtension` (`br.com.skillo.deduzai.ShareExtension`), and `RunnerTests` (`br.com.skillo.deduzai.RunnerTests`) with Android's `applicationId` and the existing `group.br.com.skillo.deduzai` App Group.
- Add Apple Privacy Manifest (`PrivacyInfo.xcprivacy`) to the iOS `Runner` target (and `ShareExtension` if required by its APIs) declaring required-reason APIs and zero tracking.
- Add `ITSAppUsesNonExemptEncryption` (`false`) and set `CFBundleDevelopmentRegion` to `pt-BR` in `ios/Runner/Info.plist`.
- Restrict iOS `TARGETED_DEVICE_FAMILY` to `"1"` (iPhone-only for V1) so App Store Review does not reject the submission for unvalidated iPad layouts.

## Capabilities

### New Capabilities
- `store-platform-compliance`: Platform-level store submission compliance for Android (Google Play) and iOS (App Store), covering manifest permissions, backup rules, bundle identifier alignment, privacy manifests, export compliance, and targeted device families.

### Modified Capabilities
<!-- No existing specs have requirement-level changes. -->

## Impact

- Android: `android/app/src/main/AndroidManifest.xml`
- iOS: `ios/Runner/Info.plist`, `ios/Runner/PrivacyInfo.xcprivacy` (new), `ios/Runner.xcodeproj/project.pbxproj`, `ios/ShareExtension/Info.plist`
- No Dart application logic or database schema changes; existing tests and offline-first behavior remain intact.
