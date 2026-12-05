import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

part 'backup_providers.g.dart';

final _logger = Logger();

/// Current operation status exposed by [BackupController].
enum BackupOperationState {
  idle,
  creatingBackup,
  inspectingBackup,
  restoringBackup;

  bool get isBusy => this != BackupOperationState.idle;
}

/// Platform adapter over native share sheet for backup archive export.
class BackupShareAdapter {
  const BackupShareAdapter();

  Future<void> shareBackupFile({
    required String filePath,
    required String subject,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'application/zip')],
        subject: subject,
      ),
    );
  }
}

/// Platform abstraction over native file picker for `.zip` backup selection.
abstract class BackupFilePickerAdapter {
  Future<String?> pickBackupZipPath();

  Future<void> clearTemporaryFiles();
}

class PlatformBackupFilePickerAdapter implements BackupFilePickerAdapter {
  const PlatformBackupFilePickerAdapter();

  @override
  Future<String?> pickBackupZipPath() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    if (result == null || result.files.isEmpty) return null;
    return result.files.single.path;
  }

  @override
  Future<void> clearTemporaryFiles() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } on Object {
      // Unsupported on desktop/test targets; safe to ignore.
    }
  }
}

@riverpod
BackupService backupService(Ref ref) => BackupService();

@riverpod
BackupShareAdapter backupShareAdapter(Ref ref) => const BackupShareAdapter();

@riverpod
BackupFilePickerAdapter backupFilePickerAdapter(Ref ref) =>
    const PlatformBackupFilePickerAdapter();

/// Reads the persisted last backup timestamp from `app_settings`
/// (`last_backup_at`).
@riverpod
Future<DateTime?> lastBackupAt(Ref ref) async {
  final dao = ref.watch(appSettingsDaoProvider);
  final raw = await dao.getValue(AppSettingsKeys.lastBackupAt);
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

/// Coordinates backup creation/sharing and rollback-safe backup restoration,
/// refreshing Riverpod state and rescheduling notifications upon commit.
@Riverpod(keepAlive: true)
class BackupController extends _$BackupController {
  @override
  BackupOperationState build() => BackupOperationState.idle;

  /// Creates a portable backup archive, opens the native share sheet, persists
  /// `last_backup_at`, and refreshes [lastBackupAtProvider].
  Future<BackupResult> createAndShareBackup() async {
    state = BackupOperationState.creatingBackup;
    try {
      final db = ref.read(databaseProvider);
      final service = ref.read(backupServiceProvider);
      final result = await service.createBackup(db);

      await ref
          .read(backupShareAdapterProvider)
          .shareBackupFile(
            filePath: result.archivePath,
            subject: 'Backup DeduzAí',
          );

      await ref
          .read(appSettingsDaoProvider)
          .setValue(
            AppSettingsKeys.lastBackupAt,
            result.manifest.createdAt.toIso8601String(),
          );
      ref.invalidate(lastBackupAtProvider);

      return result;
    } on BackupException {
      rethrow;
    } on Object catch (e) {
      throw BackupCreationException(
        technicalDetails: 'Failed during backup export or share',
        cause: e,
      );
    } finally {
      if (ref.mounted) {
        state = BackupOperationState.idle;
      }
    }
  }

  /// Opens the native `.zip` file picker and validates the selected archive
  /// without modifying live data. Returns `null` if the user cancels the
  /// picker.
  Future<StagedBackup?> pickAndInspectBackup() async {
    final picker = ref.read(backupFilePickerAdapterProvider);
    final zipPath = await picker.pickBackupZipPath();
    if (zipPath == null || zipPath.isEmpty) {
      return null;
    }

    state = BackupOperationState.inspectingBackup;
    try {
      final db = ref.read(databaseProvider);
      final service = ref.read(backupServiceProvider);
      return await service.inspectBackup(
        zipPath: zipPath,
        maxSupportedSchemaVersion: db.schemaVersion,
      );
    } on Object {
      await picker.clearTemporaryFiles();
      rethrow;
    } finally {
      if (ref.mounted) {
        state = BackupOperationState.idle;
      }
    }
  }

  /// Discards staged files when the user cancels the restore confirmation
  /// dialog.
  Future<void> cancelStagedRestore(StagedBackup staged) async {
    await ref.read(backupServiceProvider).discardStagedBackup(staged);
    await ref.read(backupFilePickerAdapterProvider).clearTemporaryFiles();
  }

  /// Executes the atomic rollback-safe restore of [staged], invalidates
  /// database/theme/reminder providers, and reschedules local notifications.
  Future<void> confirmAndRestore(StagedBackup staged) async {
    state = BackupOperationState.restoringBackup;
    final picker = ref.read(backupFilePickerAdapterProvider);
    try {
      final currentDb = ref.read(databaseProvider);
      final service = ref.read(backupServiceProvider);

      await service.restoreBackup(
        staged: staged,
        currentDb: currentDb,
        reopenDatabase: () async {
          ref.invalidate(databaseProvider);
          return ref.read(databaseProvider);
        },
        onRollbackReopen: () async {
          ref.invalidate(databaseProvider);
        },
      );

      // Refresh dependent settings/UI providers after DB swap succeeds.
      ref
        ..invalidate(lastBackupAtProvider)
        ..invalidate(themeModeProvider)
        ..invalidate(reminderFrequencyProvider)
        ..invalidate(reminderTimeOfDayProvider)
        ..invalidate(monthlyReminderEnabledProvider);

      try {
        await ref.read(notificationSchedulerProvider).scheduleAll();
      } on Object catch (e, st) {
        _logger.w(
          'Failed to reschedule notifications after restore',
          error: e,
          stackTrace: st,
        );
      }
    } finally {
      await picker.clearTemporaryFiles();
      if (ref.mounted) {
        state = BackupOperationState.idle;
      }
    }
  }
}
