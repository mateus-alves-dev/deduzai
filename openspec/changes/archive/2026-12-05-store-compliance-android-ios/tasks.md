# Tasks

## 1. Android Manifest Compliance

- [x] 1.1 Update `android/app/src/main/AndroidManifest.xml` to remove `android.permission.READ_MEDIA_IMAGES` and `android.permission.SCHEDULE_EXACT_ALARM`, add `android.permission.INTERNET`, and set `android:allowBackup="false"` on `<application>`; verify via XML inspection and `flutter build appbundle --release --target lib/main_prod.dart`
- [x] 1.2 Inspect the merged release manifest (`build/app/intermediates/merged_manifest/release/AndroidManifest.xml`) to confirm no transitive plugin re-introduces `READ_MEDIA_IMAGES` or `SCHEDULE_EXACT_ALARM` (add `tools:node="remove"` if needed) and verify `INTERNET` and `allowBackup="false"` are present in the final merged manifest

## 2. iOS Identifiers, Device Family & Info.plist

- [x] 2.1 Update `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj` across Debug, Release, and Profile configurations to `br.com.skillo.deduzai` (`Runner`), `br.com.skillo.deduzai.ShareExtension` (`ShareExtension`), and `br.com.skillo.deduzai.RunnerTests` (`RunnerTests`), and set `TARGETED_DEVICE_FAMILY = "1"` on all `Runner` and `ShareExtension` build configurations; verify via `grep -E "PRODUCT_BUNDLE_IDENTIFIER|TARGETED_DEVICE_FAMILY" ios/Runner.xcodeproj/project.pbxproj`
- [x] 2.2 Update `ios/Runner/Info.plist` to add `<key>ITSAppUsesNonExemptEncryption</key><false/>`, set `CFBundleDevelopmentRegion` to `pt-BR`, and remove the unused `UISupportedInterfaceOrientations~ipad` key; verify valid plist syntax with `plutil -lint ios/Runner/Info.plist`
- [x] 2.3 Update `ios/ShareExtension/README.md` (if it references `com.deduzai.deduzai`) so provisioning instructions match `br.com.skillo.deduzai` and `br.com.skillo.deduzai.ShareExtension`, and verify consistency with `ios/Runner/Runner.entitlements` and `ios/ShareExtension/ShareExtension.entitlements`

## 3. iOS Privacy Manifest

- [x] 3.1 Create `ios/Runner/PrivacyInfo.xcprivacy` with `NSPrivacyTracking` set to `false`, empty `NSPrivacyTrackingDomains` and `NSPrivacyCollectedDataTypes`, and declared required-reason API entries (`NSPrivacyAccessedAPICategoryFileTimestamp`, `NSPrivacyAccessedAPICategoryDiskSpace`, `NSPrivacyAccessedAPICategoryUserDefaults`) with valid Apple reason codes; register the file in `ios/Runner.xcodeproj/project.pbxproj` under `Runner` resources and verify with `plutil -lint ios/Runner/PrivacyInfo.xcprivacy`

## 4. End-to-End Build Verification

- [x] 4.1 Run `flutter analyze`, `flutter test`, `flutter build ios --no-codesign --release --target lib/main_prod.dart`, and `flutter build appbundle --release --target lib/main_prod.dart`, confirming zero errors and that `PrivacyInfo.xcprivacy` is bundled inside `build/ios/iphoneos/Runner.app/`
