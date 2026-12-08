import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'local_data_erasure_service.g.dart';

final _logger = Logger();

/// Permanently erases all locally stored user data under LGPD:
/// 1. Cancels all scheduled local notifications.
/// 2. Clears all user-generated SQLite tables inside a single transaction
///    while preserving database schema and static tax reference configuration.
/// 3. Removes all stored receipt files (images and PDFs) and residual
///    share-intake / temporary backup staging files from disk.
class LocalDataErasureService {
  LocalDataErasureService({
    required AppDatabase database,
    required NotificationService notificationService,
    ReceiptStorageHelper? storageHelper,
    Future<Directory> Function()? tempDirectoryProvider,
  }) : _db = database,
       _notificationService = notificationService,
       _storageHelper = storageHelper ?? const ReceiptStorageHelper(),
       _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory;

  static const String sharedIntakeTempDirName = 'shared_intake';

  final AppDatabase _db;
  final NotificationService _notificationService;
  final ReceiptStorageHelper _storageHelper;
  final Future<Directory> Function() _tempDirectoryProvider;

  /// Executes full local data erasure.
  Future<void> eraseAllData() async {
    // 1. Cancel scheduled local notifications.
    try {
      await _notificationService.cancelMonthlyReminder();
      await _notificationService.cancelIrSeasonReminder();
      await _notificationService.cancelPriorMonthFollowup();
    } on Object catch (e, st) {
      _logger.w(
        'Failed to cancel scheduled notifications during data erasure',
        error: e,
        stackTrace: st,
      );
    }

    // 2. Capture DB-referenced receipt filenames before clearing user tables.
    final referencedReceiptNames = await _storageHelper
        .getReferencedReceiptFileNames(_db);

    // 3. Atomically clear all user tables inside a single transaction.
    // Receipts are deleted before expenses to respect the foreign key.
    await _db.transaction(() async {
      await _db.delete(_db.receipts).go();
      await _db.delete(_db.expenses).go();
      await _db.delete(_db.recurringExpenses).go();
      await _db.delete(_db.dependents).go();
      await _db.delete(_db.filterFavorites).go();
      await _db.delete(_db.cnpjPreferences).go();
      await _db.delete(_db.monthlyCheckins).go();
      await _db.delete(_db.expenseReviews).go();
      await _db.delete(_db.syncOutbox).go();
      await _db.delete(_db.accountantLinkState).go();
      await _db.delete(_db.appSettings).go();
    });

    // 4. Delete all stored receipt files on disk while preserving database
    // files and unrelated documents.
    final docsDir = await _storageHelper.getDocumentsDirectory();
    final existingReceiptNames = await _storageHelper
        .collectExistingReceiptFileNames(
          documentsDirPath: docsDir.path,
          dbReferencedFileNames: referencedReceiptNames,
        );

    for (final fileName in existingReceiptNames) {
      if (_storageHelper.isDatabaseFileName(fileName)) continue;
      await _deleteFileQuietly(
        _storageHelper.receiptFile(docsDir.path, fileName),
      );
    }

    // 5. Clean up residual share-intake staging and temporary backup files.
    try {
      final tempDir = await _tempDirectoryProvider();
      await _deleteDirectoryQuietly(
        Directory(p.join(tempDir.path, sharedIntakeTempDirName)),
      );
      await _deleteDirectoryQuietly(
        Directory(p.join(tempDir.path, BackupService.backupsTempDirName)),
      );
    } on Object catch (e, st) {
      _logger.w(
        'Failed to clean temporary staging directories during data erasure',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> _deleteFileQuietly(File file) async {
    try {
      if (file.existsSync()) {
        await file.delete();
      }
    } on Object {
      // Best-effort cleanup.
    }
  }

  Future<void> _deleteDirectoryQuietly(Directory dir) async {
    try {
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    } on Object {
      // Best-effort cleanup.
    }
  }
}

@riverpod
LocalDataErasureService localDataErasureService(Ref ref) =>
    LocalDataErasureService(
      database: ref.watch(databaseProvider),
      notificationService: ref.watch(notificationServiceProvider),
    );
