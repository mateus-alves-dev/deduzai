# Tasks

## 1. Fiscal Copy Accuracy

- [x] 1.1 Update the monthly reminder body in `lib/features/notifications/data/notification_service.dart` from `"remédios, consultas e terapia"` to `"consultas, exames e terapia"`, audit `lib/features/tips/` for any other pharmacy/medicine deductibility inaccuracies, and update/add unit tests in `test/features/notifications/` verifying the corrected reminder copy

## 2. Backup Privacy Notice

- [x] 2.1 Add a clear Brazilian Portuguese privacy notice card on `lib/features/backup/presentation/screens/backup_screen.dart` stating that the exported `.zip` backup is not password-encrypted and contains sensitive fiscal data/receipts, recommending storage in a trusted private location; add/update widget tests in `test/features/backup/` verifying the privacy notice is rendered on the backup screen

## 3. Versioning & Release Guide

- [x] 3.1 Bump `version` in `pubspec.yaml` from `0.1.0+1` to `1.0.0+1` and verify `flutter test` and `flutter analyze` continue to pass cleanly
- [x] 3.2 Create `docs/RELEASE.md` documenting the pre-release quality gate (`flutter analyze`, `flutter test`), Android release process (`deploy_android.yml` and Play Console track promotion), iOS Xcode Archive + TestFlight/App Store Connect submission (including `br.com.skillo.deduzai`, `br.com.skillo.deduzai.ShareExtension`, and `group.br.com.skillo.deduzai` provisioning), and final store submission checklist; verify all file paths and commands referenced in `docs/RELEASE.md` match the repository
