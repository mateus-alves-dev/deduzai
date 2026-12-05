# Design

## Context

See `proposal.md` for motivation. Today:
- `android/app/src/main/AndroidManifest.xml` declares `READ_MEDIA_IMAGES` and `SCHEDULE_EXACT_ALARM`, omits `INTERNET`, and relies on Android's default `allowBackup="true"`.
- `lib/features/notifications/data/notification_service.dart` already schedules every notification with `AndroidScheduleMode.inexactAllowWhileIdle`, so exact alarms are unused.
- `lib/features/expense_entry/data/cnpj_api_service.dart` calls `https://brasilapi.com.br/api/cnpj/v1/<cnpj>`, which works in debug only because `android/app/src/debug/AndroidManifest.xml` injects `INTERNET`.
- `ios/Runner.xcodeproj/project.pbxproj` uses `com.deduzai.deduzai` while `Runner.entitlements`, `ShareExtension.entitlements`, and `android/app/build.gradle.kts` use `br.com.skillo.deduzai`.
- `ios/Runner/` has no `PrivacyInfo.xcprivacy`, no `ITSAppUsesNonExemptEncryption` key in `Info.plist`, and sets `TARGETED_DEVICE_FAMILY = "1,2"`.

## Goals / Non-Goals

**Goals:**
- Make Android and iOS project configurations pass automated store upload checks and human review policies on first submission.
- Ensure release builds have feature parity with debug builds (specifically BrasilAPI CNPJ lookup on Android).

**Non-Goals:**
- Supporting iPad adaptive layouts in V1.
- Creating App Store Connect / Google Play Console store listing copy, screenshots, or signing certificates (manual console setup).
- Modifying Dart business logic or notification scheduling semantics.

## Decisions

1. **Remove `READ_MEDIA_IMAGES` instead of declaring a Play Store photo-permission exception**
   - *Rationale*: `image_picker` and `file_picker` use the Android Photo Picker / Storage Access Framework, which does not require `READ_MEDIA_IMAGES`. Declaring it triggers mandatory Google Play policy review and rejection for non-gallery apps.
   - *Alternative*: Keep `READ_MEDIA_IMAGES` and submit a justification form — rejected because DeduzAí only performs one-time receipt selection.

2. **Remove `SCHEDULE_EXACT_ALARM` and rely solely on `inexactAllowWhileIdle`**
   - *Rationale*: Reminders are already scheduled with `AndroidScheduleMode.inexactAllowWhileIdle`. Keeping `SCHEDULE_EXACT_ALARM` violates Google Play's exact-alarm policy for non-calendar/non-alarm apps.

3. **Set `android:allowBackup="false"` explicitly**
   - *Rationale*: DeduzAí provides its own verified local ZIP backup (`local-backup-restore`). Android Auto Backup does not reliably sync arbitrary app receipt directories alongside SQLite WAL files and conflicts with the local-only privacy stance.

4. **Standardize iOS Bundle ID to `br.com.skillo.deduzai` and restrict V1 to iPhone (`TARGETED_DEVICE_FAMILY = "1"`)**
   - *Rationale*: Matches Android `applicationId` and iOS App Group `group.br.com.skillo.deduzai`, simplifying Apple Developer provisioning. Restricting to iPhone avoids App Review rejections on unverified iPad layouts.

5. **Add `PrivacyInfo.xcprivacy` to `Runner` (and register in Xcode resources build phase)**
   - *Rationale*: Required by Apple since May 2024 for apps using file timestamps, disk space, or UserDefaults APIs (including via Flutter plugins and Drift/SQLite). Setting `NSPrivacyTracking = false` and `NSPrivacyCollectedDataTypes = []` aligns with zero-tracking local-first operation.

## Risks / Trade-offs

- **Transitive Android plugin manifests re-adding `READ_MEDIA_IMAGES` or `SCHEDULE_EXACT_ALARM`** → Verify the merged release manifest (`build/app/intermediates/merged_manifest/release/AndroidManifest.xml`) and add `tools:node="remove"` only if a dependency injects them.
- **Changing iOS Bundle ID invalidates any existing local dev provisioning profiles tied to `com.deduzai.deduzai`** → Update App IDs and ShareExtension App ID in Apple Developer Portal under `br.com.skillo.deduzai*` before TestFlight upload.
- **Excluding iPad reduces reachable devices slightly** → Acceptable for V1; iPad support can be re-enabled in a future change after dedicated tablet layout verification.
