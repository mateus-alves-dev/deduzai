# Proposal

## Why

DeduzAí is an offline-first app with no cloud backend: all user records (`deduzai.db`) and fiscal receipt images live exclusively in the device's `ApplicationDocumentsDirectory`. Because Brazil's Receita Federal requires taxpayers to retain deduction proof for at least 5 years—a promise reflected in the app's Privacy Policy—and LGPD guarantees data portability, users currently face total, irreversible data loss if they lose, reset, or upgrade their phone or reinstall the app.

## What Changes

- Add an offline **local backup** workflow that snapshots the SQLite database (`deduzai.db`, all 7 tables including active and soft-deleted expenses, receipts, dependents, recurring expenses, filter favorites, CNPJ preferences, and app settings) and bundles all referenced receipt image files into a single versioned `.zip` archive with a `manifest.json` (format version, DB schema version, app version, creation timestamp, item counts, and SHA-256 checksums).
- Share/save the generated backup archive via the native OS share sheet (`share_plus`) so users can store it in iCloud Drive, Google Drive, Files, or send it to another device without introducing any DeduzAí backend.
- Add a **local restore** workflow triggered via native file picker (`file_picker`) that validates archive structure, manifest schema compatibility, and SHA-256 checksums, previews backup metadata (creation date, expense count, receipt count) to the user, and requires explicit destructive confirmation before replacing local data.
- Perform atomic, rollback-safe restore: stage and verify the archive in a temporary directory, close the live Drift `AppDatabase` connection cleanly, swap `deduzai.db` (removing stale `-wal`/`-shm`/`-journal` sidecars) and receipt files, rewrite stored receipt paths (`receipts.local_path` and `expenses.receipt_path`) to the current device's `ApplicationDocumentsDirectory`, reopen the database via Riverpod invalidation, reschedule local notifications, and clean up orphaned files—rolling back automatically if any step fails.
- Expose backup and restore entry points in the **Dados** section of `SettingsScreen` (`"Backup e restauração"`), including last backup timestamp persistence in `AppSettings`.
- Record clear out-of-scope boundaries: no DeduzAí cloud sync, no automated background cloud uploads, no cross-backup merge mode (restore is full replacement), and no password-based archive encryption in this initial version.

## Capabilities

### New Capabilities
- `local-backup-restore`: Offline creation, export, integrity verification, preview, and rollback-safe restoration of portable `.zip` backups containing the DeduzAí SQLite database and receipt files.

### Modified Capabilities

## Impact

- **Dependencies (`pubspec.yaml`)**: Add `archive` (ZIP encoding/decoding), `crypto` (SHA-256 checksums), and `file_picker` (importing `.zip` backups). Reuse existing `share_plus`, `path_provider`, `path`, `package_info_plus`, `drift`, `flutter_riverpod`, and `freezed_annotation`.
- **Database & Storage (`lib/core/database/`, `lib/core/storage/`)**:
  - Update `databaseProvider` in `lib/core/database/providers/database_providers.dart` to support clean close-and-reopen (`ref.onDispose`) without leaking SQLite handles.
  - Add `AppSettingsKeys.lastBackupAt` in `lib/core/database/tables/app_settings_table.dart` (no SQLite schema migration required since `app_settings` is a key-value table).
  - Add receipt path resolution / rewriting helpers in `lib/core/storage/` so restored receipts resolve across device transfers and iOS container UUID changes.
- **New Feature Module (`lib/features/backup/`)**: Data/domain/presentation layers for backup manifest models, archive creation, validation, atomic restore with rollback, and UI screen/dialogs.
- **Settings & Routing (`lib/features/settings/`, `lib/app/router.dart`)**: Add `"Backup e restauração"` tile under the `"Dados"` section in `SettingsScreen` and route `/settings/backup` in `router.dart`.
- **Notifications & App State**: After restore, invalidate `databaseProvider`, `themeModeProvider`, reminder providers, and invoke `notificationSchedulerProvider.scheduleAll()` so UI and scheduled reminders reflect restored settings.
- **Platform Configuration**: Verify iOS (`Info.plist` / document picker support) and Android (`AndroidManifest.xml` / scoped storage via SAF through `file_picker`) require no broad storage permissions.
