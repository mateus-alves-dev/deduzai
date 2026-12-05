# Design

## Context

See [proposal.md](proposal.md) for product motivation (5-year Receita Federal receipt retention, LGPD portability, and zero-backend offline-first architecture) and [specs/local-backup-restore/spec.md](specs/local-backup-restore/spec.md) for normative requirements.

Current codebase facts that constrain this design:
- **Database**: `AppDatabase` (`lib/core/database/app_database.dart`) uses Drift (`NativeDatabase.createInBackground`) on `<ApplicationDocumentsDirectory>/deduzai.db` at `schemaVersion = 11` with 7 tables: `expenses`, `receipts`, `cnpj_preferences`, `app_settings`, `recurring_expenses`, `filter_favorites`, and `dependents`.
- **Database DI**: `databaseProvider` (`lib/core/database/providers/database_providers.dart`) is `@Riverpod(keepAlive: true)` and currently does not register `ref.onDispose`. All 7 DAO providers `ref.watch(databaseProvider)`.
- **Receipt Storage**: `OcrService` (`lib/features/expense_entry/data/ocr_service.dart`) saves receipt JPEGs directly inside `getApplicationDocumentsDirectory()` as `receipt_<timestamp>.jpg`. `ExpenseService` persists the **full absolute path** in `receipts.local_path`, while `expenses.receipt_path` is a nullable legacy column also read by `ExportService`. `lib/core/storage/` is currently empty.
- **Settings & Sharing**: `SettingsScreen` (`lib/features/settings/presentation/screens/settings_screen.dart`) already has a `"Dados"` section (`"Comprovantes arquivados"`). `SharePlus.instance.share(ShareParams(...))` is already integrated across `AnnualSummaryScreen`, `ReceiptViewerScreen`, and `ArchivedReceiptsScreen`.
- **App State & Notifications**: `DeduzAiApp` (`lib/app/app.dart`) watches `themeModeProvider`; `NotificationScheduler.scheduleAll()` reads reminder settings from `AppSettingsDao`.

## Goals / Non-Goals

**Goals:**
- Produce transactionally consistent SQLite snapshots without closing or interrupting live app usage during backup creation.
- Guarantee cross-device and iOS reinstall portability despite absolute receipt paths stored in SQLite.
- Verify archive structure, format/schema compatibility, path safety, and SHA-256 integrity before touching live user data.
- Perform rollback-safe restore with clean Drift DB close/reopen, forward migration support, Riverpod state refresh, notification rescheduling, and orphaned receipt cleanup.
- Keep archive logic pure Dart and fully unit-testable with temporary directories and `AppDatabase.forTesting()`.

**Non-Goals:**
- Cloud sync or direct Google Drive / iCloud API integrations (delegated to native OS share sheet and file picker).
- Merging a backup with existing local records (restore is full replacement).
- Passphrase-based ZIP encryption in `formatVersion: 1` (deferred; manifest versioning keeps an upgrade path open).
- Refactoring `OcrService` to stop storing absolute paths in `receipts.local_path` for live writes (handled via path rewriting on restore to avoid breaking existing callers).

## Decisions

### 1. Portable ZIP Archive Format & `manifest.json` (`formatVersion: 1`)
**Decision:** Package backups as a standard `.zip` file named `deduzai_backup_YYYYMMDD_HHMMSS.zip` with the following layout:
```text
deduzai_backup_20261204_221500.zip
├── manifest.json
├── deduzai.db
└── receipts/
    ├── receipt_1710000000000.jpg
    └── ...
```
`manifest.json` schema (modeled with Freezed in `lib/features/backup/domain/models/backup_manifest.dart`):
```json
{
  "formatVersion": 1,
  "appVersion": "0.1.0+1",
  "schemaVersion": 11,
  "createdAt": "2026-12-04T22:15:00.000Z",
  "counts": {
    "expenses": 42,
    "archivedExpenses": 3,
    "receipts": 39,
    "dependents": 2,
    "recurringExpenses": 4
  },
  "database": {
    "entry": "deduzai.db",
    "sizeBytes": 131072,
    "sha256": "<hex>"
  },
  "receipts": [
    {
      "receiptId": "<uuid>",
      "entry": "receipts/receipt_1710000000000.jpg",
      "fileName": "receipt_1710000000000.jpg",
      "sizeBytes": 452100,
      "sha256": "<hex>"
    }
  ]
}
```
If two distinct `receipts` rows ever share a basename on disk, disambiguate the archive entry as `<receiptId>_<basename>` while recording the mapping in `manifest.json`.

**Alternatives considered:**
- *JSON export of all tables*: Would require hand-maintained serialization and migration logic for all 7 tables and future tables; bundling the SQLite DB leverages Drift's existing `MigrationStrategy` automatically.
- *Custom binary container*: Harder to inspect, debug, and support across platforms than standard ZIP.

### 2. Consistent SQLite Snapshot via `VACUUM INTO`
**Decision:** Create the database snapshot inside a temporary staging directory using SQLite's `VACUUM INTO '<escapedTempPath>'` via `AppDatabase.customStatement`.

**Rationale:** `VACUUM INTO` (supported since SQLite 3.27.0, included in `sqlite3_flutter_libs`) produces a single, defragmented, transactionally consistent SQLite file even if WAL mode or active reads are in flight, without closing the live database or copying `-wal`/`-shm` sidecars.

**Alternatives considered:**
- *`PRAGMA wal_checkpoint(TRUNCATE)` + `File.copy`*: Still vulnerable to concurrent writes and requires pausing database activity during backup.
- *Closing `AppDatabase` before copying*: Disrupts live Riverpod streams unnecessarily for a read-only backup operation.

### 3. Pure-Dart Streaming ZIP & Incremental SHA-256 (`archive` + `crypto`)
**Decision:** Add `archive` (pure Dart ZIP encoder/decoder) and `crypto` (SHA-256). Use `ZipFileEncoder` (`create` / `addFile` / `close`) for disk-backed ZIP creation and `InputFileStream` + `ZipDecoder` with incremental `sha256.bind(file.openRead()).first` for checksums. Offload heavy archive packing/unpacking to a background isolate (`Isolate.run`) where no Flutter bindings are required.

**Path traversal (Zip Slip) defense:** Before extracting any entry, normalize its path, reject absolute paths or `..` segments, and assert `p.isWithin(stagingDir.path, resolvedTargetPath)`.

**Alternatives considered:**
- *`flutter_archive`*: Depends on platform channels, complicating pure-Dart unit testing in `flutter test`.
- *In-memory `ZipEncoder().encode()`*: Loads all receipt JPEGs into RAM simultaneously, risking OOM on devices with years of receipts.

### 4. Cross-Device Receipt Path Rewriting (`lib/core/storage/`)
**Decision:** Add `lib/core/storage/receipt_storage_helper.dart` to centralize receipt storage directory resolution, SQLite sidecar path enumeration (`deduzai.db`, `-wal`, `-shm`, `-journal`), and receipt path rewriting. On restore, after extracting `receipts/*` into `getApplicationDocumentsDirectory()` and reopening the restored DB, run a single Drift transaction that updates:
- Every row in `receipts` matching a `manifest.receipts` entry to `p.join(docsDir.path, entry.fileName)` (falling back to `p.join(docsDir.path, p.basename(localPath))` for any row whose path points elsewhere).
- Every non-null `expenses.receipt_path` to `p.join(docsDir.path, p.basename(receiptPath))`.

**Rationale:** On iOS, reinstalling the app or restoring on another device changes `/var/mobile/Containers/Data/Application/<UUID>/Documents/`. Without path rewriting, `Image.file(File(receipt.localPath))` in `ReceiptViewerScreen` and `ArchivedReceiptsScreen` would fail with broken-image icons.

### 5. Atomic Swap, Rollback, Reopen, and Orphan Cleanup
**Decision:** Execute restore in five deterministic phases:
1. **Stage & Validate** (`<tempDir>/deduzai_restore_<ts>/`):
   - Extract ZIP safely (Zip Slip guard).
   - Parse & validate `manifest.json`: verify `formatVersion <= kCurrentBackupFormatVersion` (`1`) and `schemaVersion <= currentAppSchemaVersion` (`11`).
   - Verify SHA-256 checksums for `deduzai.db` and every entry in `manifest.receipts`.
   - Open staged `deduzai.db` temporarily with `NativeDatabase` (read-only / direct `PRAGMA integrity_check` and verify expected core tables exist) and close it cleanly before touching live files.
   - Return a `StagedBackup` handle + `RestorePreview` to the UI for user confirmation. (If user cancels, delete the staging directory.)
2. **Rollback Preparation** (`<tempDir>/deduzai_rollback_<ts>/`):
   - Record all pre-existing receipt filenames currently in `<docsDir>` (both DB-referenced basenames and `receipt_*` files).
   - Close live `AppDatabase`: `await currentDb.close()`.
   - Copy current `deduzai.db` and any existing `-wal`, `-shm`, `-journal` files into the rollback directory.
   - Copy any existing `<docsDir>` receipt files that would be overwritten into `<rollbackDir>/overwritten_receipts/`.
3. **Swap Files**:
   - Delete live `deduzai.db`, `deduzai.db-wal`, `deduzai.db-shm`, `deduzai.db-journal` if present.
   - Copy staged `deduzai.db` into `<docsDir>/deduzai.db`.
   - Copy staged receipt files into `<docsDir>/<fileName>`, tracking newly created filenames in memory for rollback cleanup.
4. **Reopen, Migrate & Rewrite Paths**:
   - Invalidate `databaseProvider` (updated to register `ref.onDispose(db.close)` so future disposals never leak connections).
   - Obtain the fresh `AppDatabase` instance and execute a verification query (`SELECT 1`), which triggers Drift's `MigrationStrategy.onUpgrade` if `manifest.schemaVersion < currentAppSchemaVersion`.
   - Rewrite `receipts.local_path` and `expenses.receipt_path` inside a transaction.
5. **Commit, Refresh & Cleanup**:
   - Delete orphaned receipt files in `<docsDir>`: pre-existing receipt files not present in the restored DB's referenced basenames (strictly restricted to files tracked as receipts, never touching `deduzai.db` or unrelated documents).
   - Delete staging and rollback temporary directories.
   - Invalidate `themeModeProvider`, `reminderFrequencyProvider`, `reminderTimeOfDayProvider`, and call `ref.read(notificationSchedulerProvider).scheduleAll()`.
6. **Rollback Path (on any error in phases 3–4)**:
   - Close any newly opened `AppDatabase`.
   - Remove newly written receipt files and broken `deduzai.db`/sidecars.
   - Restore `deduzai.db` (and sidecars) plus any overwritten receipt files from `<rollbackDir>`.
   - Invalidate `databaseProvider` so the app returns to its pre-restore state.
   - Clean up staging and rollback directories and rethrow a typed `BackupException`.

### 6. Native Export (`share_plus`), Import (`file_picker`), and Temp Lifecycle
**Decision:**
- Export via existing `SharePlus.instance.share(ShareParams(files: [XFile(zipFile.path, mimeType: 'application/zip')], subject: 'Backup DeduzAí'))`.
- Store generated backup archives in `<tempDir>/deduzai_backups/`. Clear older `.zip` files in that directory at the start of the next backup rather than immediately deleting after `share()` returns, preventing Android share-intent race conditions where the receiving app reads the file asynchronously.
- Import via `file_picker` (`FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'], withData: false)`). Rely on Android SAF and iOS Document Picker—no broad filesystem permissions required.

### 7. Last Backup Timestamp & Settings UI Placement
**Decision:**
- Add `AppSettingsKeys.lastBackupAt = 'last_backup_at'` in `lib/core/database/tables/app_settings_table.dart` (reuses existing `app_settings` key-value table; zero DB migration needed).
- Add a `"Backup e restauração"` `ListTile` under the `"Dados"` card in `SettingsScreen` (separated by a `Divider(height: 1)` matching the `"Legal"` card pattern), navigating via GoRouter to `/settings/backup` (`BackupRestoreScreen`).
- Feature layout follows project Clean Architecture:
  ```text
  lib/core/storage/
  └── receipt_storage_helper.dart
  lib/features/backup/
  ├── data/
  │   └── backup_archive_service.dart
  ├── domain/
  │   ├── backup_service.dart
  │   └── models/
  │       └── backup_manifest.dart
  └── presentation/
      ├── providers/
      │   └── backup_providers.dart
      └── screens/
          └── backup_restore_screen.dart
  ```

## Risks / Trade-offs

- **[Risk] Large receipt volume slows ZIP creation/verification on older devices** → Mitigation: Use disk-backed `ZipFileEncoder` and streaming SHA-256; run archive I/O off the UI isolate via `Isolate.run` while showing an indeterminate progress dialog.
- **[Risk] Unencrypted backup `.zip` contains sensitive fiscal/medical receipt data** → Mitigation: Surface an explicit Brazilian Portuguese notice on `BackupRestoreScreen` advising users to store backups in a private, trusted location; version `manifest.json` (`formatVersion: 1`) so encrypted archives can be added cleanly in `formatVersion: 2`.
- **[Risk] Active Drift stream queries across tabs error briefly while DB is closed during swap** → Mitigation: Present a non-dismissible modal progress dialog during restore so users cannot interact mid-swap, close the DB only after staging & validation pass, and immediately invalidate `databaseProvider` so all watched streams rebind cleanly.
- **[Risk] `file_picker` returns a cached copy path on Android/iOS that differs from original filename** → Mitigation: Never rely on the picked file's basename for metadata; read all metadata exclusively from `manifest.json` inside the archive, and clear `FilePicker.platform.clearTemporaryFiles()` after restore completes or cancels.
- **[Risk] Missing receipt files on disk when creating backup** → Mitigation: Check `File.exists()` before archiving each receipt; skip missing files gracefully, omit them from `manifest.receipts`, and return `missingReceiptsCount` in `BackupResult` so the UI displays a clear warning SnackBar.

## Migration Plan

- No SQLite schema migration is required (`schemaVersion` remains `11`; `last_backup_at` is stored in the existing `app_settings` table).
- `databaseProvider` gains `ref.onDispose(db.close)` — compatible with all existing providers and tests (`AppDatabase.forTesting()` overrides remain unaffected).
- Existing users upgrading to this release immediately see `"Backup e restauração"` under `"Configurações"` → `"Dados"` with status `"Nenhum backup realizado"`.
- Rollback of this feature release (if ever needed) is clean: removing the feature leaves `deduzai.db` untouched aside from a benign `last_backup_at` row in `app_settings`.
