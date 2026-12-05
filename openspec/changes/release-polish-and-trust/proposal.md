# Proposal

## Why

Before publishing DeduzAí `1.0.0` to external taxpayers, a few trust-sensitive details need polish: the monthly reminder copy currently mentions `"remédios"` (pharmacy medicines are not deductible in Brazilian IRPF unless included in a hospital bill), the backup screen exports an unencrypted `.zip` containing fiscal records and receipts without explicitly warning users to store it safely, `pubspec.yaml` is still at `0.1.0+1`, and only Android has a documented/automated release pipeline (`deploy_android.yml`) while iOS TestFlight/App Store release steps are not yet formalized.

## What Changes

- Revise Brazilian Portuguese fiscal reminder copy in `NotificationService` (and audit user-facing IR tips) so it never suggests non-deductible expenses such as standalone pharmacy medicines (`"remédios"`), replacing it with legitimately deductible examples (`"consultas, exames e terapia"`).
- Add an explicit privacy notice on the local backup screen (`local-backup-restore`) informing users that the exported `.zip` backup is unencrypted and contains sensitive fiscal receipts, recommending storage in a protected location.
- Bump the app version in `pubspec.yaml` from `0.1.0+1` to `1.0.0+1` for public store launch.
- Document and standardize the iOS release workflow (TestFlight / App Store Connect checklist and build/archive steps matching `deploy_android.yml` conventions) under `docs/RELEASE.md`.

## Capabilities

### New Capabilities
- `release-readiness`: Public `1.0.0` release standards including fiscally accurate reminder copy, version readiness, and repeatable Android + iOS release documentation.

### Modified Capabilities
- `local-backup-restore`: Add explicit unencrypted-archive privacy guidance before users export and share a `.zip` backup.

## Impact

- Notifications: `lib/features/notifications/data/notification_service.dart` (and tests)
- Backup UI: `lib/features/backup/presentation/screens/backup_screen.dart` (and widget tests)
- Versioning & release docs: `pubspec.yaml`, `docs/RELEASE.md` (new)
- No database schema changes or breaking API changes.
