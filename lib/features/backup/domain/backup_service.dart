import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/backup/data/backup_archive_service.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Orchestrates offline backup archive creation, inspection, and rollback-safe
/// local restoration.
class BackupService {
  BackupService({
    ReceiptStorageHelper? storageHelper,
    BackupArchiveService? archiveService,
    Future<Directory> Function()? tempDirectoryProvider,
    Future<String> Function()? appVersionProvider,
    DateTime Function()? nowProvider,
  }) : _storageHelper = storageHelper ?? const ReceiptStorageHelper(),
       _archiveService = archiveService ?? const BackupArchiveService(),
       _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _appVersionProvider = appVersionProvider ?? _defaultAppVersionProvider,
       _nowProvider = nowProvider ?? DateTime.now;

  static const String backupsTempDirName = 'deduzai_backups';
  static const String _backupFilePrefix = 'deduzai_backup_';
  static const String _overwrittenReceiptsDirName = 'overwritten_receipts';

  final ReceiptStorageHelper _storageHelper;
  final BackupArchiveService _archiveService;
  final Future<Directory> Function() _tempDirectoryProvider;
  final Future<String> Function() _appVersionProvider;
  final DateTime Function() _nowProvider;

  static Future<String> _defaultAppVersionProvider() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version}+${info.buildNumber}';
  }

  /// Creates a portable `.zip` backup containing a consistent `VACUUM INTO`
  /// snapshot of [db], all existing receipt files referenced by the database
  /// (including soft-deleted expenses), and a checksummed `manifest.json`.
  Future<BackupResult> createBackup(AppDatabase db) async {
    final nowLocal = _nowProvider();
    final createdAtUtc = nowLocal.toUtc();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(nowLocal);
    final archiveFileName = '$_backupFilePrefix$timestamp.zip';

    final tempDir = await _tempDirectoryProvider();
    final docsDir = await _storageHelper.getDocumentsDirectory();
    final backupsDir = Directory(p.join(tempDir.path, backupsTempDirName));
    final stagingDir = Directory(
      p.join(
        tempDir.path,
        'deduzai_backup_stage_${createdAtUtc.microsecondsSinceEpoch}',
      ),
    );
    final outputZipPath = p.join(backupsDir.path, archiveFileName);

    try {
      await _clearOldTempBackups(backupsDir);
      await stagingDir.create(recursive: true);

      // 1. Produce a transactionally consistent SQLite snapshot without
      // closing the live database.
      final snapshotFile = File(
        p.join(stagingDir.path, BackupArchiveService.databaseEntryName),
      );
      final escapedSnapshotPath = snapshotFile.path.replaceAll("'", "''");
      await db.customStatement("VACUUM INTO '$escapedSnapshotPath'");

      // 2. Collect domain counts across tables.
      final allExpenses = await db.select(db.expenses).get();
      final activeExpensesCount =
          allExpenses.where((e) => e.deletedAt == null).length;
      final archivedExpensesCount = allExpenses.length - activeExpensesCount;

      final allDependents = await db.select(db.dependents).get();
      final activeDependentsCount =
          allDependents.where((d) => d.deletedAt == null).length;

      final allRecurring = await db.select(db.recurringExpenses).get();
      final activeRecurringCount =
          allRecurring.where((r) => r.deletedAt == null).length;

      // 3. Collect every referenced receipt (including soft-deleted expenses),
      // disambiguating basename collisions and skipping missing disk files.
      final allReceipts = await db.select(db.receipts).get();
      final usedFileNames = <String>{};
      final receiptEntries = <BackupReceiptEntry>[];
      final archiveFileMap = <String, File>{};
      var missingReceiptsCount = 0;

      for (final receipt in allReceipts) {
        final sourceFile = _resolveExistingReceiptFile(
          localPath: receipt.localPath,
          docsDirPath: docsDir.path,
        );
        if (sourceFile == null) {
          missingReceiptsCount++;
          continue;
        }

        final baseName = _storageHelper.extractBasename(sourceFile.path);
        final effectiveBase = baseName.isNotEmpty
            ? baseName
            : 'receipt_${receipt.id}';
        final fileName = _disambiguateFileName(
          receiptId: receipt.id,
          baseName: effectiveBase,
          usedNames: usedFileNames,
        );
        usedFileNames.add(fileName);

        final entryPath = '${BackupArchiveService.receiptsDirName}/$fileName';
        final sizeBytes = await sourceFile.length();
        final sha = await _archiveService.computeFileSha256(sourceFile);

        receiptEntries.add(
          BackupReceiptEntry(
            receiptId: receipt.id,
            entry: entryPath,
            fileName: fileName,
            sizeBytes: sizeBytes,
            sha256: sha,
          ),
        );
        archiveFileMap[entryPath] = sourceFile;
      }

      // 4. Build manifest using dynamic db.schemaVersion (never hardcoded).
      final dbSizeBytes = await snapshotFile.length();
      final dbSha = await _archiveService.computeFileSha256(snapshotFile);
      final appVersion = await _appVersionProvider();

      final manifest = BackupManifest(
        formatVersion: kCurrentBackupFormatVersion,
        appVersion: appVersion,
        schemaVersion: db.schemaVersion,
        createdAt: createdAtUtc,
        counts: BackupCounts(
          expenses: activeExpensesCount,
          archivedExpenses: archivedExpensesCount,
          receipts: receiptEntries.length,
          dependents: activeDependentsCount,
          recurringExpenses: activeRecurringCount,
        ),
        database: BackupFileEntry(
          entry: BackupArchiveService.databaseEntryName,
          sizeBytes: dbSizeBytes,
          sha256: dbSha,
        ),
        receipts: receiptEntries,
      );

      // 5. Encode streaming ZIP archive into <tempDir>/deduzai_backups/.
      await _archiveService.createArchive(
        outputZipPath: outputZipPath,
        databaseFile: snapshotFile,
        manifest: manifest,
        receiptEntries: archiveFileMap,
      );

      final zipSizeBytes = await File(outputZipPath).length();
      return BackupResult(
        archivePath: outputZipPath,
        fileName: archiveFileName,
        manifest: manifest,
        sizeBytes: zipSizeBytes,
        missingReceiptsCount: missingReceiptsCount,
      );
    } on BackupException {
      await _deleteFileQuietly(File(outputZipPath));
      rethrow;
    } on Object catch (e) {
      await _deleteFileQuietly(File(outputZipPath));
      throw BackupCreationException(
        technicalDetails: 'Failed while creating backup',
        cause: e,
      );
    } finally {
      await _deleteDirectoryQuietly(stagingDir);
    }
  }

  /// Phase 1: Extracts [zipPath] into a temporary staging directory and runs
  /// full structural, path-safety, version-compatibility, SHA-256, and SQLite
  /// integrity checks without touching live user data.
  Future<StagedBackup> inspectBackup({
    required String zipPath,
    required int maxSupportedSchemaVersion,
  }) async {
    final tempDir = await _tempDirectoryProvider();
    final stamp = _nowProvider().toUtc().microsecondsSinceEpoch;
    final stagingDirPath = p.join(tempDir.path, 'deduzai_restore_$stamp');

    return _archiveService.extractAndValidateArchive(
      zipPath: zipPath,
      stagingDirPath: stagingDirPath,
      maxSupportedSchemaVersion: maxSupportedSchemaVersion,
    );
  }

  /// Deletes temporary files created during [inspectBackup] when the user
  /// cancels restore before confirmation.
  Future<void> discardStagedBackup(StagedBackup staged) =>
      _deleteDirectoryQuietly(Directory(staged.stagingDirPath));

  /// Phases 2–5: Prepares a rollback snapshot, closes [currentDb], atomically
  /// swaps the database (removing stale SQLite sidecars) and receipt files,
  /// reopens the database via [reopenDatabase] (triggering forward migrations
  /// when needed), rewrites receipt paths for the current device, and cleans
  /// up orphaned pre-restore receipt files.
  ///
  /// If any error occurs during file swap or reopen/migration/path-rewriting,
  /// automatically rolls back to the pre-restore database and receipt files,
  /// calls [onRollbackReopen] so callers can rebind live providers, cleans up
  /// temporary directories, and throws [BackupRestoreException].
  Future<void> restoreBackup({
    required StagedBackup staged,
    required AppDatabase currentDb,
    required Future<AppDatabase> Function() reopenDatabase,
    Future<void> Function()? onRollbackReopen,
  }) async {
    final tempDir = await _tempDirectoryProvider();
    final docsDir = await _storageHelper.getDocumentsDirectory();
    if (!docsDir.existsSync()) {
      await docsDir.create(recursive: true);
    }

    final stamp = _nowProvider().toUtc().microsecondsSinceEpoch;
    final rollbackDir = Directory(
      p.join(tempDir.path, 'deduzai_rollback_$stamp'),
    );
    final overwrittenReceiptsDir = Directory(
      p.join(rollbackDir.path, _overwrittenReceiptsDirName),
    );
    final stagingDir = Directory(staged.stagingDirPath);

    final backedUpDbFileNames = <String>[];
    final overwrittenReceiptFileNames = <String>{};
    final newlyCreatedReceiptFileNames = <String>{};
    var preExistingReceiptFileNames = <String>{};
    var liveDbClosed = false;
    AppDatabase? reopenedDb;

    try {
      // Phase 2: Rollback snapshot preparation.
      final preExistingDbRefs = await _storageHelper
          .getReferencedReceiptFileNames(currentDb);
      preExistingReceiptFileNames = await _storageHelper
          .collectExistingReceiptFileNames(
            documentsDirPath: docsDir.path,
            dbReferencedFileNames: preExistingDbRefs,
          );

      await currentDb.close();
      liveDbClosed = true;

      await rollbackDir.create(recursive: true);
      await overwrittenReceiptsDir.create(recursive: true);

      // Copy current deduzai.db and any SQLite sidecars into rollbackDir.
      for (final dbFile in _storageHelper.allDatabaseFiles(docsDir.path)) {
        if (dbFile.existsSync()) {
          final name = p.basename(dbFile.path);
          await dbFile.copy(p.join(rollbackDir.path, name));
          backedUpDbFileNames.add(name);
        }
      }

      // Copy any existing receipt files that incoming backup entries will
      // overwrite so rollback can restore them byte-for-byte.
      for (final receiptEntry in staged.manifest.receipts) {
        final existingDest = _storageHelper.receiptFile(
          docsDir.path,
          receiptEntry.fileName,
        );
        if (existingDest.existsSync() &&
            !overwrittenReceiptFileNames.contains(receiptEntry.fileName)) {
          await existingDest.copy(
            p.join(overwrittenReceiptsDir.path, receiptEntry.fileName),
          );
          overwrittenReceiptFileNames.add(receiptEntry.fileName);
        }
      }

      // Phase 3: Swap database (removing stale sidecars) and receipt files.
      for (final dbFile in _storageHelper.allDatabaseFiles(docsDir.path)) {
        await _deleteFileQuietly(dbFile);
      }

      final liveDbFile = _storageHelper.databaseFile(docsDir.path);
      await File(staged.databaseFilePath).copy(liveDbFile.path);

      for (final receiptEntry in staged.manifest.receipts) {
        final stagedReceiptPath = BackupArchiveService.resolveSafeEntryPath(
          staged.stagingDirPath,
          receiptEntry.entry,
        );
        final destFile = _storageHelper.receiptFile(
          docsDir.path,
          receiptEntry.fileName,
        );
        if (!overwrittenReceiptFileNames.contains(receiptEntry.fileName)) {
          newlyCreatedReceiptFileNames.add(receiptEntry.fileName);
        }
        await File(stagedReceiptPath).copy(destFile.path);
      }

      // Phase 4: Reopen database, trigger forward migrations, verify queries,
      // and rewrite receipt paths to current documents directory.
      reopenedDb = await reopenDatabase();
      await reopenedDb.customSelect('SELECT 1').get();
      await reopenedDb.select(reopenedDb.expenses).get();
      await reopenedDb.select(reopenedDb.receipts).get();

      final receiptIdToFileName = <String, String>{
        for (final entry in staged.manifest.receipts)
          entry.receiptId: entry.fileName,
      };
      await _storageHelper.rewriteReceiptPaths(
        db: reopenedDb,
        documentsDirPath: docsDir.path,
        receiptIdToFileName: receiptIdToFileName,
      );

      // Phase 5: Post-commit orphaned receipt cleanup (strictly restricted to
      // tracked pre-existing receipt files not referenced by restored DB).
      final restoredReferencedNames = await _storageHelper
          .getReferencedReceiptFileNames(reopenedDb);
      final incomingFileNames = staged.manifest.receipts
          .map((e) => e.fileName)
          .toSet();
      final keepNames = {...restoredReferencedNames, ...incomingFileNames};

      for (final preExistingName in preExistingReceiptFileNames) {
        if (keepNames.contains(preExistingName)) continue;
        if (_storageHelper.isDatabaseFileName(preExistingName)) continue;
        await _deleteFileQuietly(
          _storageHelper.receiptFile(docsDir.path, preExistingName),
        );
      }
    } on Object catch (error) {
      // Phase 6: Automatic rollback on any swap/reopen/migration failure.
      var rolledBack = false;
      if (liveDbClosed) {
        rolledBack = await _performRollback(
          docsDirPath: docsDir.path,
          rollbackDir: rollbackDir,
          overwrittenReceiptsDir: overwrittenReceiptsDir,
          backedUpDbFileNames: backedUpDbFileNames,
          overwrittenReceiptFileNames: overwrittenReceiptFileNames,
          newlyCreatedReceiptFileNames: newlyCreatedReceiptFileNames,
          reopenedDb: reopenedDb,
          onRollbackReopen: onRollbackReopen,
        );
      } else {
        // Failed before touching live files; pre-restore data is untouched.
        rolledBack = true;
      }

      if (error is BackupRestoreException) rethrow;
      throw BackupRestoreException(
        rolledBack: rolledBack,
        technicalDetails: 'Restore failed during phase execution',
        cause: error,
      );
    } finally {
      await _deleteDirectoryQuietly(stagingDir);
      await _deleteDirectoryQuietly(rollbackDir);
    }
  }

  Future<bool> _performRollback({
    required String docsDirPath,
    required Directory rollbackDir,
    required Directory overwrittenReceiptsDir,
    required List<String> backedUpDbFileNames,
    required Set<String> overwrittenReceiptFileNames,
    required Set<String> newlyCreatedReceiptFileNames,
    required AppDatabase? reopenedDb,
    required Future<void> Function()? onRollbackReopen,
  }) async {
    try {
      if (reopenedDb != null) {
        try {
          await reopenedDb.close();
        } on Object {
          // Best-effort close before replacing files.
        }
      }

      // Remove newly created receipt files from the failed swap.
      for (final createdName in newlyCreatedReceiptFileNames) {
        if (_storageHelper.isDatabaseFileName(createdName)) continue;
        await _deleteFileQuietly(
          _storageHelper.receiptFile(docsDirPath, createdName),
        );
      }

      // Remove broken DB and sidecars, then restore pre-restore snapshot.
      for (final dbFile in _storageHelper.allDatabaseFiles(docsDirPath)) {
        await _deleteFileQuietly(dbFile);
      }
      for (final name in backedUpDbFileNames) {
        final snapshot = File(p.join(rollbackDir.path, name));
        if (snapshot.existsSync()) {
          await snapshot.copy(p.join(docsDirPath, name));
        }
      }

      // Restore any overwritten receipt files.
      for (final name in overwrittenReceiptFileNames) {
        final snapshot = File(p.join(overwrittenReceiptsDir.path, name));
        if (snapshot.existsSync()) {
          await snapshot.copy(
            _storageHelper.receiptFile(docsDirPath, name).path,
          );
        }
      }

      if (onRollbackReopen != null) {
        await onRollbackReopen();
      }
      return true;
    } on Object {
      return false;
    }
  }

  File? _resolveExistingReceiptFile({
    required String localPath,
    required String docsDirPath,
  }) {
    final direct = File(localPath);
    if (direct.existsSync()) return direct;

    final baseName = _storageHelper.extractBasename(localPath);
    if (baseName.isNotEmpty) {
      final fallback = _storageHelper.receiptFile(docsDirPath, baseName);
      if (fallback.existsSync()) return fallback;
    }
    return null;
  }

  String _disambiguateFileName({
    required String receiptId,
    required String baseName,
    required Set<String> usedNames,
  }) {
    if (!usedNames.contains(baseName)) return baseName;
    final sanitizedId = receiptId.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
    var candidate = '${sanitizedId}_$baseName';
    var counter = 2;
    while (usedNames.contains(candidate)) {
      candidate = '${sanitizedId}_${counter}_$baseName';
      counter++;
    }
    return candidate;
  }

  Future<void> _clearOldTempBackups(Directory backupsDir) async {
    if (!backupsDir.existsSync()) {
      await backupsDir.create(recursive: true);
      return;
    }
    await for (final entity in backupsDir.list(followLinks: false)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.zip')) {
        await _deleteFileQuietly(entity);
      }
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
