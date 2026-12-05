import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_manifest.freezed.dart';
part 'backup_manifest.g.dart';

/// Current portable backup archive format version supported by this build.
const int kCurrentBackupFormatVersion = 1;

/// Metadata and integrity manifest stored as `manifest.json` inside a backup
/// `.zip` archive.
@freezed
abstract class BackupManifest with _$BackupManifest {
  // Freezed forwards @JsonSerializable from factory constructors to the
  // generated concrete class.
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory BackupManifest({
    required int formatVersion,
    required String appVersion,
    required int schemaVersion,
    required DateTime createdAt,
    required BackupCounts counts,
    required BackupFileEntry database,
    required List<BackupReceiptEntry> receipts,
  }) = _BackupManifest;

  factory BackupManifest.fromJson(Map<String, dynamic> json) =>
      _$BackupManifestFromJson(json);
}

/// Summary counts of domain records included in the backup snapshot.
@freezed
abstract class BackupCounts with _$BackupCounts {
  const factory BackupCounts({
    required int expenses,
    required int archivedExpenses,
    required int receipts,
    required int dependents,
    required int recurringExpenses,
  }) = _BackupCounts;

  factory BackupCounts.fromJson(Map<String, dynamic> json) =>
      _$BackupCountsFromJson(json);
}

/// Archive entry descriptor and SHA-256 digest for a single file (such as
/// `deduzai.db`).
@freezed
abstract class BackupFileEntry with _$BackupFileEntry {
  const factory BackupFileEntry({
    required String entry,
    required int sizeBytes,
    required String sha256,
  }) = _BackupFileEntry;

  factory BackupFileEntry.fromJson(Map<String, dynamic> json) =>
      _$BackupFileEntryFromJson(json);
}

/// Portable receipt file entry mapping a database receipt ID to its relative
/// archive path, destination filename, size, and SHA-256 checksum.
@freezed
abstract class BackupReceiptEntry with _$BackupReceiptEntry {
  const factory BackupReceiptEntry({
    required String receiptId,
    required String entry,
    required String fileName,
    required int sizeBytes,
    required String sha256,
  }) = _BackupReceiptEntry;

  factory BackupReceiptEntry.fromJson(Map<String, dynamic> json) =>
      _$BackupReceiptEntryFromJson(json);
}

/// Result returned after creating a local backup `.zip` archive.
@freezed
abstract class BackupResult with _$BackupResult {
  const factory BackupResult({
    required String archivePath,
    required String fileName,
    required BackupManifest manifest,
    required int sizeBytes,
    @Default(0) int missingReceiptsCount,
  }) = _BackupResult;
}

/// User-facing preview shown in the destructive restore confirmation dialog.
@freezed
abstract class RestorePreview with _$RestorePreview {
  const factory RestorePreview({
    required DateTime createdAt,
    required String appVersion,
    required int schemaVersion,
    required int expenseCount,
    required int archivedExpenseCount,
    required int receiptCount,
    required int dependentCount,
    required int recurringExpenseCount,
    required int databaseSizeBytes,
  }) = _RestorePreview;

  factory RestorePreview.fromManifest(BackupManifest manifest) =>
      RestorePreview(
        createdAt: manifest.createdAt,
        appVersion: manifest.appVersion,
        schemaVersion: manifest.schemaVersion,
        expenseCount: manifest.counts.expenses,
        archivedExpenseCount: manifest.counts.archivedExpenses,
        receiptCount: manifest.counts.receipts,
        dependentCount: manifest.counts.dependents,
        recurringExpenseCount: manifest.counts.recurringExpenses,
        databaseSizeBytes: manifest.database.sizeBytes,
      );
}

/// Handle to a validated backup extracted into a temporary staging directory,
/// awaiting explicit user confirmation or cancellation.
@freezed
abstract class StagedBackup with _$StagedBackup {
  const factory StagedBackup({
    required String stagingDirPath,
    required String databaseFilePath,
    required String receiptsDirPath,
    required BackupManifest manifest,
    required RestorePreview preview,
  }) = _StagedBackup;
}

/// Sealed error hierarchy for backup and restore failures, carrying user-facing
/// Brazilian Portuguese messages.
sealed class BackupException implements Exception {
  const BackupException({
    required this.userMessage,
    this.technicalDetails,
    this.cause,
  });

  final String userMessage;
  final String? technicalDetails;
  final Object? cause;

  @override
  String toString() {
    final details = technicalDetails != null ? ' ($technicalDetails)' : '';
    return 'BackupException: $userMessage$details';
  }
}

/// Thrown when the selected file is not a valid `.zip`, lacks required entries
/// (`manifest.json` or `deduzai.db`), contains malformed JSON, or fails SQLite
/// structure checks.
final class InvalidBackupArchiveException extends BackupException {
  const InvalidBackupArchiveException({
    super.userMessage = 'Arquivo de backup inválido ou corrompido.',
    super.technicalDetails,
    super.cause,
  });
}

/// Thrown when a SHA-256 integrity check fails for the database or any bundled
/// receipt file.
final class BackupIntegrityException extends BackupException {
  const BackupIntegrityException({
    super.userMessage = 'Falha na verificação de integridade do backup.',
    super.technicalDetails,
    super.cause,
  });
}

/// Thrown when `manifest.json` declares a `formatVersion` or `schemaVersion`
/// newer than supported by the installed app.
final class UnsupportedBackupVersionException extends BackupException {
  const UnsupportedBackupVersionException({
    this.formatVersion,
    this.schemaVersion,
    super.userMessage =
        'Este backup foi criado por uma versão mais recente do DeduzAí. '
        'Atualize o aplicativo para restaurar.',
    super.technicalDetails,
    super.cause,
  });

  final int? formatVersion;
  final int? schemaVersion;
}

/// Thrown when a `.zip` entry contains directory traversal (`..`) or absolute
/// paths (Zip Slip).
final class UnsafeBackupPathException extends BackupException {
  const UnsafeBackupPathException({
    required this.unsafeEntryPath,
    super.userMessage = 'Arquivo de backup inválido ou corrompido.',
    super.technicalDetails,
    super.cause,
  });

  final String unsafeEntryPath;
}

/// Thrown when backup archive creation fails (e.g. disk space or I/O error).
final class BackupCreationException extends BackupException {
  const BackupCreationException({
    super.userMessage =
        'Não foi possível criar o backup. Verifique o espaço disponível '
        'e tente novamente.',
    super.technicalDetails,
    super.cause,
  });
}

/// Thrown when restoring a staged backup fails during swap or reopen.
final class BackupRestoreException extends BackupException {
  const BackupRestoreException({
    required this.rolledBack,
    String? userMessage,
    super.technicalDetails,
    super.cause,
  }) : super(
         userMessage:
             userMessage ??
             (rolledBack
                 ? 'Não foi possível restaurar o backup. '
                     'Seus dados anteriores foram preservados.'
                 : 'Não foi possível restaurar o backup.'),
       );

  final bool rolledBack;
}
