import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Centralizes database file/sidecar path resolution, receipt file naming,
/// and cross-device receipt path rewriting.
class ReceiptStorageHelper {
  const ReceiptStorageHelper({
    Future<Directory> Function()? documentsDirectoryProvider,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  static const String databaseFileName = 'deduzai.db';
  static const List<String> sqliteSidecarSuffixes = [
    '-wal',
    '-shm',
    '-journal',
  ];
  static const String receiptFilePrefix = 'receipt_';

  final Future<Directory> Function() _documentsDirectoryProvider;

  /// Resolves the application documents directory where `deduzai.db` and
  /// receipt files live.
  Future<Directory> getDocumentsDirectory() => _documentsDirectoryProvider();

  /// Reserves a unique path for a new receipt in app storage.
  Future<File> newReceiptFile(String extension) async {
    final directory = await getDocumentsDirectory();
    return receiptFile(
      directory.path,
      '$receiptFilePrefix${const Uuid().v4()}.$extension',
    );
  }

  /// Removes a temporary or unsaved copy if it still exists.
  static Future<void> deleteCopy(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // The file may already have been removed by the OS or its owner.
    }
  }

  /// Returns the main SQLite database file handle for [documentsDirPath].
  File databaseFile(String documentsDirPath) =>
      File(p.join(documentsDirPath, databaseFileName));

  /// Returns the SQLite sidecar file handles (`-wal`, `-shm`, `-journal`).
  List<File> databaseSidecarFiles(String documentsDirPath) => [
    for (final suffix in sqliteSidecarSuffixes)
      File(p.join(documentsDirPath, '$databaseFileName$suffix')),
  ];

  /// Returns the main database file followed by all SQLite sidecar files.
  List<File> allDatabaseFiles(String documentsDirPath) => [
    databaseFile(documentsDirPath),
    ...databaseSidecarFiles(documentsDirPath),
  ];

  /// Resolves a receipt file handle inside [documentsDirPath].
  File receiptFile(String documentsDirPath, String fileName) =>
      File(p.join(documentsDirPath, fileName));

  /// Extracts the portable basename from a stored receipt path, normalizing
  /// both POSIX and Windows path separators.
  String extractBasename(String filePath) {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) return '';
    final normalized = trimmed.replaceAll(r'\', '/');
    final base = p.posix.basename(normalized);
    if (base == '.' || base == '..' || base == '/') return '';
    return base;
  }

  /// Returns true if [fileName] is the SQLite database file or one of its
  /// sidecars.
  bool isDatabaseFileName(String fileName) {
    if (fileName == databaseFileName) return true;
    for (final suffix in sqliteSidecarSuffixes) {
      if (fileName == '$databaseFileName$suffix') return true;
    }
    return false;
  }

  /// Returns true if [fileName] follows the DeduzAí receipt naming convention
  /// (for any file extension).
  bool isReceiptFileName(String fileName) =>
      fileName.startsWith(receiptFilePrefix) && !isDatabaseFileName(fileName);

  /// Queries all receipt basenames referenced by `receipts.local_path` and
  /// non-null `expenses.receipt_path` (including soft-deleted expenses).
  Future<Set<String>> getReferencedReceiptFileNames(AppDatabase db) async {
    final names = <String>{};

    final receiptRows = await db.select(db.receipts).get();
    for (final row in receiptRows) {
      final base = extractBasename(row.localPath);
      if (base.isNotEmpty) {
        names.add(base);
      }
    }

    final expenseRows = await (db.select(
      db.expenses,
    )..where((e) => e.receiptPath.isNotNull())).get();
    for (final row in expenseRows) {
      final rawPath = row.receiptPath;
      if (rawPath != null) {
        final base = extractBasename(rawPath);
        if (base.isNotEmpty) {
          names.add(base);
        }
      }
    }

    return names;
  }

  /// Lists pre-existing receipt filenames present on disk in
  /// [documentsDirPath], combining [dbReferencedFileNames] with any
  /// `receipt_*` files (regardless of extension), while excluding database
  /// files and unrelated documents.
  Future<Set<String>> collectExistingReceiptFileNames({
    required String documentsDirPath,
    required Set<String> dbReferencedFileNames,
  }) async {
    final dir = Directory(documentsDirPath);
    if (!dir.existsSync()) return {};

    final result = <String>{};
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final base = p.basename(entity.path);
      if (isDatabaseFileName(base)) continue;
      if (dbReferencedFileNames.contains(base) || isReceiptFileName(base)) {
        result.add(base);
      }
    }
    return result;
  }

  /// Rewrites `receipts.local_path` and non-null `expenses.receipt_path`
  /// inside a single transaction so every stored path resolves inside
  /// [documentsDirPath].
  ///
  /// When [receiptIdToFileName] contains a receipt's ID (for example when
  /// collision disambiguation occurred during backup), that mapped filename is
  /// used; otherwise the existing path's basename is preserved regardless of
  /// file extension.
  Future<void> rewriteReceiptPaths({
    required AppDatabase db,
    required String documentsDirPath,
    Map<String, String> receiptIdToFileName = const {},
  }) async {
    await db.transaction(() async {
      final receiptRows = await db.select(db.receipts).get();

      // Track original receipt paths per expense so legacy
      // `expenses.receiptPath` inherits any disambiguated filename from its
      // corresponding receipt row.
      final remappedByExpenseAndOldPath = <(String, String), String>{};

      for (final row in receiptRows) {
        final mappedName = receiptIdToFileName[row.id];
        final fileName = (mappedName != null && mappedName.isNotEmpty)
            ? mappedName
            : extractBasename(row.localPath);
        if (fileName.isEmpty) continue;

        final newPath = p.join(documentsDirPath, fileName);
        remappedByExpenseAndOldPath[(row.expenseId, row.localPath)] = fileName;

        if (row.localPath != newPath) {
          await (db.update(db.receipts)..where((r) => r.id.equals(row.id)))
              .write(ReceiptsCompanion(localPath: Value(newPath)));
        }
      }

      final expenseRows = await (db.select(
        db.expenses,
      )..where((e) => e.receiptPath.isNotNull())).get();

      for (final row in expenseRows) {
        final oldPath = row.receiptPath;
        if (oldPath == null || oldPath.trim().isEmpty) continue;

        final remapped = remappedByExpenseAndOldPath[(row.id, oldPath)];
        final fileName = (remapped != null && remapped.isNotEmpty)
            ? remapped
            : extractBasename(oldPath);
        if (fileName.isEmpty) continue;

        final newPath = p.join(documentsDirPath, fileName);
        if (oldPath != newPath) {
          await (db.update(db.expenses)..where((e) => e.id.equals(row.id)))
              .write(ExpensesCompanion(receiptPath: Value(newPath)));
        }
      }
    });
  }
}
