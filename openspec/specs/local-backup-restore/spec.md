# local-backup-restore Specification

## Purpose

Enables DeduzAí users to create, export, verify, and safely restore portable local backups of all tax-deductible expense data and receipt files entirely offline, protecting against device loss or reinstallation over the 5-year Receita Federal retention period.

## Requirements

### Requirement: Backup and restore entry point in Settings
The system SHALL expose a `"Backup e restauração"` entry under the `"Dados"` section of Settings that opens a dedicated backup management screen displaying the last backup timestamp and actions to create or restore a backup.

#### Scenario: User opens backup screen before any backup exists
- **WHEN** the user opens `"Configurações"` and taps `"Backup e restauração"` under `"Dados"`
- **THEN** the backup screen SHALL display `"Nenhum backup realizado"` as the last backup status, an informational note about retaining fiscal receipts for 5 years, a `"Criar backup"` action, and a `"Restaurar backup"` action

#### Scenario: User opens backup screen after a previous backup
- **WHEN** the user has previously completed a backup and opens `"Backup e restauração"`
- **THEN** the screen SHALL display the formatted date and time of the last backup (e.g., `"Último backup em dd/MM/yyyy às HH:mm"`)

### Requirement: Portable backup archive creation
The system SHALL generate a single self-contained `.zip` backup archive containing a consistent snapshot of the entire local database, all referenced receipt files, and a versioned `manifest.json` with SHA-256 integrity checksums.

#### Scenario: Full backup includes active and archived data
- **WHEN** the user initiates `"Criar backup"` with active expenses, soft-deleted expenses with archived receipts, dependents, recurring expenses, filter favorites, CNPJ preferences, and app settings
- **THEN** the system SHALL produce a `.zip` file named `deduzai_backup_YYYYMMDD_HHMMSS.zip` containing the consistent database snapshot, every existing receipt file referenced by the database (including receipts of soft-deleted expenses), and a `manifest.json` recording the backup format version, database schema version, app version, UTC creation timestamp, expense and receipt counts, and SHA-256 checksums for the database and each bundled receipt

#### Scenario: Backup succeeds with empty database
- **WHEN** the user initiates `"Criar backup"` with zero expenses and zero receipts stored
- **THEN** the system SHALL still generate a valid `.zip` archive with the database snapshot and a `manifest.json` reporting zero expenses and zero receipts

#### Scenario: Missing receipt file on disk during backup
- **WHEN** a database receipt record points to a file path that no longer exists on disk during backup creation
- **THEN** the system SHALL complete the backup with all remaining existing receipt files, omit the missing file from the archive checksum list, record the missing count in the result summary, and inform the user via a warning message

#### Scenario: Backup archive uses portable relative receipt references
- **WHEN** the system packages receipt files into the backup archive
- **THEN** the archive SHALL store receipt files under a relative `receipts/` directory and record portable filename mappings in `manifest.json` independent of the source device's absolute filesystem path

### Requirement: Native backup sharing and status persistence
The system SHALL present the generated `.zip` backup through the platform's native share sheet and persist the last backup timestamp upon completion.

#### Scenario: User creates and shares a backup
- **WHEN** backup archive generation succeeds
- **THEN** the system SHALL open the native share sheet with the generated `.zip` file so the user can save it to local files, cloud drive, or send it to another device
- **AND** the system SHALL persist the backup timestamp as the last backup date and update the screen status

#### Scenario: Temporary export cleanup
- **WHEN** backup generation fails mid-process due to insufficient storage or I/O error
- **THEN** the system SHALL remove any partially written temporary files, keep existing app data untouched, and show an error message in Brazilian Portuguese

### Requirement: Backup archive selection and integrity validation
The system SHALL allow the user to select a `.zip` file via the native file picker and MUST validate archive structure, manifest schema, version compatibility, path safety, and SHA-256 checksums before modifying any local data.

#### Scenario: User cancels file selection
- **WHEN** the user taps `"Restaurar backup"` and dismisses the file picker without selecting a file
- **THEN** the system SHALL return to the backup screen with no error and no changes to local data

#### Scenario: Corrupted or non-backup file rejected
- **WHEN** the user selects a file that is not a valid `.zip`, lacks `manifest.json` or the database entry, or has malformed JSON
- **THEN** the system SHALL reject the file with `"Arquivo de backup inválido ou corrompido."` and leave existing local data unchanged

#### Scenario: Checksum mismatch rejected
- **WHEN** the computed SHA-256 checksum of the extracted database or any bundled receipt file does not match the value in `manifest.json`
- **THEN** the system SHALL abort the restore, delete temporary staged files, display `"Falha na verificação de integridade do backup."`, and leave existing local data unchanged

#### Scenario: Unsupported newer schema or format version rejected
- **WHEN** `manifest.json` declares a backup format version or database schema version newer than what the installed app supports
- **THEN** the system SHALL reject the backup with `"Este backup foi criado por uma versão mais recente do DeduzAí. Atualize o aplicativo para restaurar."` and leave existing local data unchanged

#### Scenario: Unsafe archive entry path rejected
- **WHEN** a `.zip` entry contains directory traversal segments (such as `..`) or absolute paths
- **THEN** the system SHALL reject the archive immediately before writing outside the temporary staging directory and leave existing local data unchanged

### Requirement: Restore preview and destructive confirmation
The system SHALL display a summary of a validated backup and require explicit user confirmation before replacing current local data.

#### Scenario: User reviews backup preview and cancels
- **WHEN** a selected backup passes validation
- **THEN** the system SHALL present a confirmation dialog showing the backup creation date, number of expenses, number of receipts, and a warning `"Os dados atuais deste dispositivo serão substituídos pelos dados do backup."`
- **AND** if the user taps `"Cancelar"`, the system SHALL discard staged files and leave existing local data untouched

#### Scenario: User confirms destructive restore
- **WHEN** the user taps `"Restaurar"` in the confirmation dialog
- **THEN** the system SHALL begin the restore operation and display a non-dismissible progress indicator until completion or failure

### Requirement: Atomic rollback-safe restore and state refresh
The system SHALL replace the local database and receipt files atomically with automatic rollback on failure, rewrite receipt paths for the current device, remove orphaned receipt files, and refresh live app state.

#### Scenario: Successful restore on same or new device
- **WHEN** the user confirms restore of a valid backup
- **THEN** the system SHALL close the active database connection, replace the local database file while removing stale SQLite journal/WAL/SHM sidecars, copy restored receipt files into the app documents directory, rewrite stored receipt paths to resolve in the current device's documents directory, reopen the database, refresh all active UI state (expenses, summary, theme, settings), reschedule local notifications according to restored preferences, and display `"Backup restaurado com sucesso."`

#### Scenario: Restoring an older compatible database schema
- **WHEN** the user restores a valid backup whose database schema version is older than the installed app's schema version
- **THEN** reopening the restored database SHALL execute the app's forward schema migrations cleanly so all queries work without error

#### Scenario: Orphaned receipt cleanup after restore
- **WHEN** local receipt files existed on the device prior to restore and are not referenced by the restored database
- **THEN** the system SHALL remove those orphaned receipt files after the new database is verified open so stale files do not accumulate on disk

#### Scenario: Automatic rollback on restore failure
- **WHEN** an I/O error or database verification error occurs while swapping the database or receipt files during restore
- **THEN** the system SHALL restore the pre-existing database and receipt files from the local rollback snapshot, reopen the previous database, clean up temporary staging files, and display a clear Brazilian Portuguese error message without losing pre-restore user data

### Requirement: Offline-only operation and privacy
The system SHALL execute backup creation, validation, and restoration strictly on-device without initiating network calls or transmitting user data to DeduzAí servers.

#### Scenario: Backup and restore with airplane mode enabled
- **WHEN** the device has no network connectivity
- **THEN** the user SHALL be able to create a local backup archive and restore a locally stored backup archive without network errors

### Requirement: Unencrypted backup archive privacy notice
The backup management screen SHALL display a clear Brazilian Portuguese privacy notice informing users that the exported `.zip` archive is not password-encrypted and contains sensitive fiscal records and receipts, advising them to store the file in a secure personal location.

#### Scenario: User views the backup screen before exporting
- **WHEN** the user opens `"Backup e restauração"` from Settings
- **THEN** the screen displays an explicit notice stating that the `.zip` backup is not encrypted and should be saved in a trusted private location (avoiding public or shared channels)
