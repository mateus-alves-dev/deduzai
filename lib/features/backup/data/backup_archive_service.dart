import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

/// Pure-Dart streaming ZIP archive engine with SHA-256 verification, Zip Slip
/// defense, manifest validation, and SQLite integrity checking.
class BackupArchiveService {
  const BackupArchiveService();

  static const String manifestFileName = 'manifest.json';
  static const String databaseEntryName = 'deduzai.db';
  static const String receiptsDirName = 'receipts';
  static const Set<String> _coreRequiredTables = {'expenses', 'receipts'};
  static const List<int> _sqliteMagicHeader = [
    0x53, 0x51, 0x4c, 0x69, 0x74, 0x65, 0x20, 0x66, // "SQLite f"
    0x6f, 0x72, 0x6d, 0x61, 0x74, 0x20, 0x33, 0x00, // "ormat 3\0"
  ];

  /// Computes the lowercase hex SHA-256 digest of [file] incrementally without
  /// loading the entire file into memory.
  Future<String> computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// Creates a portable `.zip` backup archive at [outputZipPath] containing
  /// `manifest.json`, `deduzai.db`, and all [receiptEntries] (mapping relative
  /// archive path -> source file).
  Future<void> createArchive({
    required String outputZipPath,
    required File databaseFile,
    required BackupManifest manifest,
    required Map<String, File> receiptEntries,
  }) async {
    final manifestJson = const JsonEncoder.withIndent('  ').convert(
      manifest.toJson(),
    );
    final receiptPaths = <String, String>{
      for (final entry in receiptEntries.entries) entry.key: entry.value.path,
    };
    final databaseFilePath = databaseFile.path;

    try {
      await Isolate.run(
        () => _encodeArchiveInIsolate(
          outputZipPath: outputZipPath,
          databaseFilePath: databaseFilePath,
          manifestJson: manifestJson,
          receiptPaths: receiptPaths,
        ),
      );
    } on BackupException {
      await _deleteFileQuietly(File(outputZipPath));
      rethrow;
    } on Object catch (e) {
      await _deleteFileQuietly(File(outputZipPath));
      throw BackupCreationException(
        technicalDetails: 'Failed to encode backup archive',
        cause: e,
      );
    }
  }

  /// Extracts [zipPath] safely into [stagingDirPath] and validates structure,
  /// path safety (Zip Slip), manifest schema, format/schema compatibility,
  /// SHA-256 checksums, and SQLite integrity.
  ///
  /// On any validation failure, [stagingDirPath] is removed before throwing a
  /// typed [BackupException].
  Future<StagedBackup> extractAndValidateArchive({
    required String zipPath,
    required String stagingDirPath,
    required int maxSupportedSchemaVersion,
    int maxSupportedFormatVersion = kCurrentBackupFormatVersion,
  }) async {
    final zipFile = File(zipPath);
    if (!zipFile.existsSync()) {
      throw const InvalidBackupArchiveException(
        technicalDetails: 'Backup archive file does not exist',
      );
    }

    final stagingDir = Directory(stagingDirPath);
    try {
      if (stagingDir.existsSync()) {
        await stagingDir.delete(recursive: true);
      }
      await stagingDir.create(recursive: true);

      // Phase A: Extract safely inside background isolate with Zip Slip guard.
      await Isolate.run(
        () => _extractArchiveInIsolate(
          zipPath: zipPath,
          stagingDirPath: stagingDirPath,
        ),
      );

      // Phase B: Read and parse manifest.json.
      final manifestFile = File(p.join(stagingDirPath, manifestFileName));
      if (!manifestFile.existsSync()) {
        throw const InvalidBackupArchiveException(
          technicalDetails: 'manifest.json is missing from archive',
        );
      }

      final BackupManifest manifest;
      try {
        final rawJson = await manifestFile.readAsString();
        final decoded = jsonDecode(rawJson);
        if (decoded is! Map<String, dynamic>) {
          throw const InvalidBackupArchiveException(
            technicalDetails: 'manifest.json root is not a JSON object',
          );
        }
        manifest = BackupManifest.fromJson(decoded);
      } on BackupException {
        rethrow;
      } on Object catch (e) {
        throw InvalidBackupArchiveException(
          technicalDetails: 'Malformed manifest.json',
          cause: e,
        );
      }

      // Phase C: Validate format & schema version compatibility.
      if (manifest.formatVersion < 1 || manifest.schemaVersion < 1) {
        throw const InvalidBackupArchiveException(
          technicalDetails:
              'Invalid formatVersion or schemaVersion in manifest',
        );
      }
      if (manifest.formatVersion > maxSupportedFormatVersion ||
          manifest.schemaVersion > maxSupportedSchemaVersion) {
        throw UnsupportedBackupVersionException(
          formatVersion: manifest.formatVersion,
          schemaVersion: manifest.schemaVersion,
          technicalDetails:
              'Backup format=${manifest.formatVersion} '
              '(max=$maxSupportedFormatVersion), '
              'schema=${manifest.schemaVersion} '
              '(max=$maxSupportedSchemaVersion)',
        );
      }

      // Phase D: Validate manifest entry paths & presence on disk.
      final dbPath = resolveSafeEntryPath(
        stagingDirPath,
        manifest.database.entry,
      );
      final dbFile = File(dbPath);
      if (!dbFile.existsSync()) {
        throw const InvalidBackupArchiveException(
          technicalDetails: 'Database entry is missing from archive',
        );
      }

      final receiptEntryFiles = <(BackupReceiptEntry, File)>[];
      for (final receipt in manifest.receipts) {
        _validateSafeFileName(receipt.fileName);
        final receiptPath = resolveSafeEntryPath(stagingDirPath, receipt.entry);
        final receiptFile = File(receiptPath);
        if (!receiptFile.existsSync()) {
          throw BackupIntegrityException(
            technicalDetails:
                'Receipt entry "${receipt.entry}" listed in manifest '
                'is missing from archive',
          );
        }
        receiptEntryFiles.add((receipt, receiptFile));
      }

      // Phase E: Verify SHA-256 checksums for database and all receipts.
      final dbSha = await computeFileSha256(dbFile);
      if (dbSha.toLowerCase() != manifest.database.sha256.toLowerCase()) {
        throw const BackupIntegrityException(
          technicalDetails: 'Database SHA-256 checksum mismatch',
        );
      }

      for (final (receipt, receiptFile) in receiptEntryFiles) {
        final actualSha = await computeFileSha256(receiptFile);
        if (actualSha.toLowerCase() != receipt.sha256.toLowerCase()) {
          throw BackupIntegrityException(
            technicalDetails:
                'Receipt SHA-256 checksum mismatch for ${receipt.entry}',
          );
        }
      }

      // Phase F: Verify SQLite magic header, PRAGMA integrity_check,
      // user_version compatibility, and required core tables.
      await _verifyStagedSqliteDatabase(
        dbFile: dbFile,
        maxSupportedSchemaVersion: maxSupportedSchemaVersion,
      );

      return StagedBackup(
        stagingDirPath: stagingDirPath,
        databaseFilePath: dbFile.path,
        receiptsDirPath: p.join(stagingDirPath, receiptsDirName),
        manifest: manifest,
        preview: RestorePreview.fromManifest(manifest),
      );
    } on Object {
      await _deleteDirectoryQuietly(stagingDir);
      rethrow;
    }
  }

  /// Validates [rawEntryName] against Zip Slip path traversal and returns the
  /// canonical target path guaranteed to be strictly within [stagingDirPath].
  static String resolveSafeEntryPath(
    String stagingDirPath,
    String rawEntryName,
  ) {
    if (rawEntryName.isEmpty || rawEntryName.contains('\x00')) {
      throw UnsafeBackupPathException(
        unsafeEntryPath: rawEntryName,
        technicalDetails: 'Empty or NUL-containing archive entry path',
      );
    }

    final normalizedSlashes = rawEntryName.replaceAll(r'\', '/');
    if (normalizedSlashes.startsWith('/') ||
        RegExp('^[a-zA-Z]:').hasMatch(normalizedSlashes)) {
      throw UnsafeBackupPathException(
        unsafeEntryPath: rawEntryName,
        technicalDetails: 'Absolute archive entry path rejected',
      );
    }

    final segments = normalizedSlashes.split('/');
    for (final segment in segments) {
      if (segment == '..') {
        throw UnsafeBackupPathException(
          unsafeEntryPath: rawEntryName,
          technicalDetails: 'Parent directory traversal segment rejected',
        );
      }
    }

    final stagingRoot = p.canonicalize(stagingDirPath);
    final candidate = p.canonicalize(p.join(stagingRoot, normalizedSlashes));
    if (!p.isWithin(stagingRoot, candidate)) {
      throw UnsafeBackupPathException(
        unsafeEntryPath: rawEntryName,
        technicalDetails: 'Resolved path escapes staging root',
      );
    }

    return candidate;
  }

  static void _validateSafeFileName(String fileName) {
    if (fileName.isEmpty ||
        fileName.contains('\x00') ||
        fileName.contains('/') ||
        fileName.contains(r'\') ||
        fileName == '.' ||
        fileName == '..') {
      throw UnsafeBackupPathException(
        unsafeEntryPath: fileName,
        technicalDetails: 'Unsafe receipt fileName in manifest',
      );
    }
  }

  Future<void> _verifyStagedSqliteDatabase({
    required File dbFile,
    required int maxSupportedSchemaVersion,
  }) async {
    // Check SQLite magic header bytes before opening via native driver.
    final raf = await dbFile.open();
    final List<int> header;
    try {
      header = await raf.read(_sqliteMagicHeader.length);
    } finally {
      await raf.close();
    }

    if (header.length < _sqliteMagicHeader.length) {
      throw const InvalidBackupArchiveException(
        technicalDetails: 'Database file is too small to be a valid SQLite DB',
      );
    }
    for (var i = 0; i < _sqliteMagicHeader.length; i++) {
      if (header[i] != _sqliteMagicHeader[i]) {
        throw const InvalidBackupArchiveException(
          technicalDetails: 'Database file does not have SQLite 3 magic header',
        );
      }
    }

    final executor = NativeDatabase(
      dbFile,
      enableMigrations: false,
      setup: (rawDb) => rawDb.execute('PRAGMA query_only = ON;'),
    );

    try {
      await executor.ensureOpen(_ReadOnlyInspectionUser());

      final integrityRows = await executor.runSelect(
        'PRAGMA integrity_check',
        const [],
      );
      if (integrityRows.isEmpty) {
        throw const InvalidBackupArchiveException(
          technicalDetails: 'PRAGMA integrity_check returned no rows',
        );
      }
      final integrityValue = integrityRows.first.values.first
          ?.toString()
          .toLowerCase();
      if (integrityValue != 'ok') {
        throw InvalidBackupArchiveException(
          technicalDetails: 'PRAGMA integrity_check failed: $integrityValue',
        );
      }

      final userVersionRows = await executor.runSelect(
        'PRAGMA user_version',
        const [],
      );
      final userVersion =
          (userVersionRows.firstOrNull?.values.first as num?)?.toInt() ?? 0;
      if (userVersion > maxSupportedSchemaVersion) {
        throw UnsupportedBackupVersionException(
          schemaVersion: userVersion,
          technicalDetails:
              'SQLite user_version=$userVersion exceeds '
              'maxSupportedSchemaVersion=$maxSupportedSchemaVersion',
        );
      }

      final tableRows = await executor.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
        const [],
      );
      final tableNames = tableRows
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();
      if (!tableNames.containsAll(_coreRequiredTables)) {
        throw InvalidBackupArchiveException(
          technicalDetails:
              'Staged database missing core tables: '
              '${_coreRequiredTables.difference(tableNames).join(', ')}',
        );
      }
    } on BackupException {
      rethrow;
    } on Object catch (e) {
      throw InvalidBackupArchiveException(
        technicalDetails: 'Failed to inspect staged SQLite database',
        cause: e,
      );
    } finally {
      await executor.close();
    }
  }

  static Future<void> _encodeArchiveInIsolate({
    required String outputZipPath,
    required String databaseFilePath,
    required String manifestJson,
    required Map<String, String> receiptPaths,
  }) async {
    final outputFile = File(outputZipPath);
    if (!outputFile.parent.existsSync()) {
      await outputFile.parent.create(recursive: true);
    }

    final encoder = ZipFileEncoder()..create(outputZipPath);
    try {
      encoder.addArchiveFile(
        ArchiveFile.string(manifestFileName, manifestJson),
      );
      await encoder.addFile(File(databaseFilePath), databaseEntryName);
      for (final entry in receiptPaths.entries) {
        await encoder.addFile(File(entry.value), entry.key);
      }
    } finally {
      await encoder.close();
    }
  }

  static Future<void> _extractArchiveInIsolate({
    required String zipPath,
    required String stagingDirPath,
  }) async {
    final inputStream = InputFileStream(zipPath);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(inputStream);
      } on Object catch (e) {
        throw InvalidBackupArchiveException(
          technicalDetails: 'Failed to decode ZIP archive',
          cause: e,
        );
      }

      if (archive.isEmpty) {
        throw const InvalidBackupArchiveException(
          technicalDetails: 'Archive is empty or not a valid ZIP file',
        );
      }

      // First pass: validate EVERY entry path before writing any bytes to disk.
      final safeTargets = <(ArchiveFile, String)>[];
      for (final entry in archive) {
        if (entry.isSymbolicLink || entry.symbolicLink != null) {
          throw UnsafeBackupPathException(
            unsafeEntryPath: entry.name,
            technicalDetails: 'Symbolic links are not allowed in backup ZIPs',
          );
        }
        final trimmed = entry.name.endsWith('/') || entry.name.endsWith(r'\')
            ? entry.name.substring(0, entry.name.length - 1)
            : entry.name;
        if (trimmed.isEmpty) continue;

        final targetPath = resolveSafeEntryPath(stagingDirPath, trimmed);
        safeTargets.add((entry, targetPath));
      }

      // Second pass: stream validated entries into stagingDirPath.
      for (final (entry, targetPath) in safeTargets) {
        if (!entry.isFile) {
          await Directory(targetPath).create(recursive: true);
          continue;
        }
        final targetFile = File(targetPath);
        if (!targetFile.parent.existsSync()) {
          await targetFile.parent.create(recursive: true);
        }
        final outputStream = OutputFileStream(targetPath);
        try {
          entry.writeContent(outputStream);
        } finally {
          await outputStream.close();
        }
      }
    } on BackupException {
      rethrow;
    } on Object catch (e) {
      throw InvalidBackupArchiveException(
        technicalDetails: 'Failed to extract ZIP archive',
        cause: e,
      );
    } finally {
      await inputStream.close();
    }
  }

  static Future<void> _deleteFileQuietly(File file) async {
    try {
      if (file.existsSync()) {
        await file.delete();
      }
    } on Object {
      // Best-effort cleanup.
    }
  }

  static Future<void> _deleteDirectoryQuietly(Directory dir) async {
    try {
      if (dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    } on Object {
      // Best-effort cleanup.
    }
  }
}

class _ReadOnlyInspectionUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
