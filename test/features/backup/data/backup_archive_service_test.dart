import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/features/backup/data/backup_archive_service.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late BackupArchiveService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('backup_archive_test_');
    service = const BackupArchiveService();
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// Creates a real SQLite file initialized by [AppDatabase] and returns the
  /// file alongside its dynamic `schemaVersion`.
  Future<({File dbFile, int schemaVersion})> createSampleSqliteDb(
    String name,
  ) async {
    final dbFile = File(p.join(tempDir.path, name));
    final db = AppDatabase.forTesting(NativeDatabase(dbFile));
    final version = db.schemaVersion;
    // Trigger database creation & schema initialization.
    await db.select(db.expenses).get();
    await db.close();
    return (dbFile: dbFile, schemaVersion: version);
  }

  Future<({String zipPath, BackupManifest manifest, int schemaVersion})>
      createValidBackupZip({
    int? overrideFormatVersion,
    int? overrideSchemaVersion,
    String? overrideDbSha256,
    String? overrideReceiptSha256,
  }) async {
    final (:dbFile, :schemaVersion) = await createSampleSqliteDb('source.db');
    final receiptJpg = File(p.join(tempDir.path, 'receipt_1.jpg'));
    await receiptJpg.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
    final receiptPdf = File(p.join(tempDir.path, 'nota_fiscal.pdf'));
    await receiptPdf.writeAsString('%PDF-1.4 fake receipt pdf content');

    final dbSha = overrideDbSha256 ?? await service.computeFileSha256(dbFile);
    final jpgSha =
        overrideReceiptSha256 ?? await service.computeFileSha256(receiptJpg);
    final pdfSha = await service.computeFileSha256(receiptPdf);

    final manifest = BackupManifest(
      formatVersion: overrideFormatVersion ?? kCurrentBackupFormatVersion,
      appVersion: '0.1.0+1',
      schemaVersion: overrideSchemaVersion ?? schemaVersion,
      createdAt: DateTime.utc(2026, 12, 4, 22, 15),
      counts: const BackupCounts(
        expenses: 2,
        archivedExpenses: 0,
        receipts: 2,
        dependents: 0,
        recurringExpenses: 0,
      ),
      database: BackupFileEntry(
        entry: BackupArchiveService.databaseEntryName,
        sizeBytes: await dbFile.length(),
        sha256: dbSha,
      ),
      receipts: [
        BackupReceiptEntry(
          receiptId: 'rec-jpg',
          entry: 'receipts/receipt_1.jpg',
          fileName: 'receipt_1.jpg',
          sizeBytes: await receiptJpg.length(),
          sha256: jpgSha,
        ),
        BackupReceiptEntry(
          receiptId: 'rec-pdf',
          entry: 'receipts/nota_fiscal.pdf',
          fileName: 'nota_fiscal.pdf',
          sizeBytes: await receiptPdf.length(),
          sha256: pdfSha,
        ),
      ],
    );

    final zipPath = p.join(tempDir.path, 'backup.zip');
    await service.createArchive(
      outputZipPath: zipPath,
      databaseFile: dbFile,
      manifest: manifest,
      receiptEntries: {
        'receipts/receipt_1.jpg': receiptJpg,
        'receipts/nota_fiscal.pdf': receiptPdf,
      },
    );

    return (zipPath: zipPath, manifest: manifest, schemaVersion: schemaVersion);
  }

  group('BackupArchiveService', () {
    test(
      'creates and validates a valid backup archive with multiple extensions',
      () async {
      final (:zipPath, :manifest, :schemaVersion) =
          await createValidBackupZip();
      final stagingDir = p.join(tempDir.path, 'staging_valid');

      final staged = await service.extractAndValidateArchive(
        zipPath: zipPath,
        stagingDirPath: stagingDir,
        maxSupportedSchemaVersion: schemaVersion,
      );

      expect(staged.manifest, equals(manifest));
      expect(staged.preview.expenseCount, 2);
      expect(staged.preview.receiptCount, 2);
      expect(File(staged.databaseFilePath).existsSync(), isTrue);
      expect(
        File(p.join(staged.receiptsDirPath, 'receipt_1.jpg')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(staged.receiptsDirPath, 'nota_fiscal.pdf')).existsSync(),
        isTrue,
      );
    });

    test('rejects non-ZIP / corrupted file and cleans staging directory',
        () async {
      final bogusFile = File(p.join(tempDir.path, 'not_a_zip.zip'));
      await bogusFile.writeAsString('this is definitely not a zip archive');
      final stagingDir = p.join(tempDir.path, 'staging_corrupt');

      await expectLater(
        service.extractAndValidateArchive(
          zipPath: bogusFile.path,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(
          isA<InvalidBackupArchiveException>().having(
            (e) => e.userMessage,
            'userMessage',
            'Arquivo de backup inválido ou corrompido.',
          ),
        ),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects archive missing manifest.json', () async {
      final zipPath = p.join(tempDir.path, 'no_manifest.zip');
      final encoder = ZipFileEncoder()
        ..create(zipPath)
        ..addArchiveFile(ArchiveFile.string('deduzai.db', 'dummy'));
      await encoder.close();

      final stagingDir = p.join(tempDir.path, 'staging_no_manifest');
      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(isA<InvalidBackupArchiveException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects archive with malformed manifest JSON', () async {
      final zipPath = p.join(tempDir.path, 'bad_json.zip');
      // Wait: also check malformed manifest JSON.
      final encoder = ZipFileEncoder()
        ..create(zipPath)
        ..addArchiveFile(
          ArchiveFile.string('manifest.json', '{not valid json'),
        );
      await encoder.close();

      final stagingDir = p.join(tempDir.path, 'staging_bad_json');
      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(isA<InvalidBackupArchiveException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects tampered database SHA-256 checksum', () async {
      final (:zipPath, manifest: _, :schemaVersion) =
          await createValidBackupZip(
        overrideDbSha256: '0' * 64,
      );
      final stagingDir = p.join(tempDir.path, 'staging_bad_db_sha');

      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: schemaVersion,
        ),
        throwsA(
          isA<BackupIntegrityException>().having(
            (e) => e.userMessage,
            'userMessage',
            'Falha na verificação de integridade do backup.',
          ),
        ),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects tampered receipt SHA-256 checksum', () async {
      final (:zipPath, manifest: _, :schemaVersion) =
          await createValidBackupZip(
        overrideReceiptSha256: 'f' * 64,
      );
      final stagingDir = p.join(tempDir.path, 'staging_bad_rec_sha');

      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: schemaVersion,
        ),
        throwsA(isA<BackupIntegrityException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects unsupported newer formatVersion', () async {
      final (:zipPath, manifest: _, :schemaVersion) =
          await createValidBackupZip(
        overrideFormatVersion: kCurrentBackupFormatVersion + 1,
      );
      final stagingDir = p.join(tempDir.path, 'staging_future_format');

      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: schemaVersion,
        ),
        throwsA(
          isA<UnsupportedBackupVersionException>().having(
            (e) => e.userMessage,
            'userMessage',
            'Este backup foi criado por uma versão mais recente do DeduzAí. '
                'Atualize o aplicativo para restaurar.',
          ),
        ),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects unsupported newer schemaVersion', () async {
      final (:zipPath, manifest: _, :schemaVersion) =
          await createValidBackupZip(
        overrideSchemaVersion: 99,
      );
      final stagingDir = p.join(tempDir.path, 'staging_future_schema');

      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: schemaVersion,
        ),
        throwsA(isA<UnsupportedBackupVersionException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects Zip Slip path traversal entries without writing outside dir',
        () async {
      final zipPath = p.join(tempDir.path, 'zip_slip.zip');
      final escapedFile = File(p.join(tempDir.path, 'escaped.txt'));
      final encoder = ZipFileEncoder()
        ..create(zipPath)
        ..addArchiveFile(ArchiveFile.string('../escaped.txt', 'pwned'))
        ..addArchiveFile(
          ArchiveFile.string('manifest.json', jsonEncode(<String, dynamic>{})),
        );
      await encoder.close();

      final stagingDir = p.join(tempDir.path, 'staging_zip_slip');
      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(isA<UnsafeBackupPathException>()),
      );

      expect(escapedFile.existsSync(), isFalse);
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects absolute entry paths inside ZIP', () async {
      final zipPath = p.join(tempDir.path, 'abs_path.zip');
      final encoder = ZipFileEncoder()
        ..create(zipPath)
        ..addArchiveFile(ArchiveFile.string('/tmp/evil.txt', 'bad'));
      await encoder.close();

      final stagingDir = p.join(tempDir.path, 'staging_abs_path');
      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(isA<UnsafeBackupPathException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });

    test('rejects archive whose deduzai.db is not a valid SQLite database',
        () async {
      final fakeDb = File(p.join(tempDir.path, 'fake.db'));
      await fakeDb.writeAsString('not a sqlite database at all');
      final sha = await service.computeFileSha256(fakeDb);

      final manifest = BackupManifest(
        formatVersion: kCurrentBackupFormatVersion,
        appVersion: '0.1.0+1',
        schemaVersion: 11,
        createdAt: DateTime.utc(2026),
        counts: const BackupCounts(
          expenses: 0,
          archivedExpenses: 0,
          receipts: 0,
          dependents: 0,
          recurringExpenses: 0,
        ),
        database: BackupFileEntry(
          entry: 'deduzai.db',
          sizeBytes: await fakeDb.length(),
          sha256: sha,
        ),
        receipts: const [],
      );

      final zipPath = p.join(tempDir.path, 'fake_db.zip');
      await service.createArchive(
        outputZipPath: zipPath,
        databaseFile: fakeDb,
        manifest: manifest,
        receiptEntries: const {},
      );

      final stagingDir = p.join(tempDir.path, 'staging_fake_db');
      await expectLater(
        service.extractAndValidateArchive(
          zipPath: zipPath,
          stagingDirPath: stagingDir,
          maxSupportedSchemaVersion: 11,
        ),
        throwsA(isA<InvalidBackupArchiveException>()),
      );
      expect(Directory(stagingDir).existsSync(), isFalse);
    });
  });
}
