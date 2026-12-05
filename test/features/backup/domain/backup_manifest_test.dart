import 'dart:convert';

import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackupManifest JSON serialization', () {
    test('round-trips complete manifest with nested models', () {
      final createdAt = DateTime.utc(2026, 12, 4, 22, 15);
      final manifest = BackupManifest(
        formatVersion: kCurrentBackupFormatVersion,
        appVersion: '0.1.0+1',
        schemaVersion: 11,
        createdAt: createdAt,
        counts: const BackupCounts(
          expenses: 42,
          archivedExpenses: 3,
          receipts: 39,
          dependents: 2,
          recurringExpenses: 4,
        ),
        database: const BackupFileEntry(
          entry: 'deduzai.db',
          sizeBytes: 131072,
          sha256: 'abc123',
        ),
        receipts: const [
          BackupReceiptEntry(
            receiptId: 'rec-1',
            entry: 'receipts/receipt_1710000000000.jpg',
            fileName: 'receipt_1710000000000.jpg',
            sizeBytes: 452100,
            sha256: 'def456',
          ),
          BackupReceiptEntry(
            receiptId: 'rec-2',
            entry: 'receipts/nota_fiscal.pdf',
            fileName: 'nota_fiscal.pdf',
            sizeBytes: 120000,
            sha256: 'ghi789',
          ),
        ],
      );

      final encoded = jsonEncode(manifest.toJson());
      final decodedMap = jsonDecode(encoded) as Map<String, dynamic>;
      final restored = BackupManifest.fromJson(decodedMap);

      expect(restored, equals(manifest));
      expect(decodedMap['formatVersion'], 1);
      expect(decodedMap['appVersion'], '0.1.0+1');
      expect(decodedMap['schemaVersion'], 11);
      expect(decodedMap['createdAt'], '2026-12-04T22:15:00.000Z');
      expect((decodedMap['counts'] as Map<String, dynamic>)['expenses'], 42);
      expect(
        (decodedMap['database'] as Map<String, dynamic>)['entry'],
        'deduzai.db',
      );
      expect((decodedMap['receipts'] as List<dynamic>).length, 2);
    });

    test('round-trips empty receipts list', () {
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
        database: const BackupFileEntry(
          entry: 'deduzai.db',
          sizeBytes: 4096,
          sha256: '0000',
        ),
        receipts: const [],
      );

      final restored = BackupManifest.fromJson(
        jsonDecode(jsonEncode(manifest.toJson())) as Map<String, dynamic>,
      );

      expect(restored, equals(manifest));
      expect(restored.receipts, isEmpty);
    });
  });

  group('RestorePreview.fromManifest', () {
    test('maps manifest metadata and counts accurately', () {
      final createdAt = DateTime.utc(2026, 5, 10, 14, 30);
      final manifest = BackupManifest(
        formatVersion: kCurrentBackupFormatVersion,
        appVersion: '1.2.3+4',
        schemaVersion: 11,
        createdAt: createdAt,
        counts: const BackupCounts(
          expenses: 15,
          archivedExpenses: 2,
          receipts: 12,
          dependents: 1,
          recurringExpenses: 3,
        ),
        database: const BackupFileEntry(
          entry: 'deduzai.db',
          sizeBytes: 65536,
          sha256: 'hash',
        ),
        receipts: const [],
      );

      final preview = RestorePreview.fromManifest(manifest);
      expect(preview.createdAt, createdAt);
      expect(preview.appVersion, '1.2.3+4');
      expect(preview.schemaVersion, 11);
      expect(preview.expenseCount, 15);
      expect(preview.archivedExpenseCount, 2);
      expect(preview.receiptCount, 12);
      expect(preview.dependentCount, 1);
      expect(preview.recurringExpenseCount, 3);
      expect(preview.databaseSizeBytes, 65536);
    });
  });

  group('BackupException hierarchy', () {
    test('provides normative Brazilian Portuguese user messages', () {
      const invalid = InvalidBackupArchiveException();
      expect(invalid.userMessage, 'Arquivo de backup inválido ou corrompido.');

      const integrity = BackupIntegrityException();
      expect(
        integrity.userMessage,
        'Falha na verificação de integridade do backup.',
      );

      const unsupported = UnsupportedBackupVersionException(
        formatVersion: 2,
        schemaVersion: 99,
      );
      expect(
        unsupported.userMessage,
        'Este backup foi criado por uma versão mais recente do DeduzAí. '
        'Atualize o aplicativo para restaurar.',
      );

      const unsafePath = UnsafeBackupPathException(
        unsafeEntryPath: '../evil.txt',
      );
      expect(
        unsafePath.userMessage,
        'Arquivo de backup inválido ou corrompido.',
      );
      expect(unsafePath.unsafeEntryPath, '../evil.txt');

      const creation = BackupCreationException();
      expect(creation.userMessage, contains('Não foi possível criar o backup'));

      const restoreRolledBack = BackupRestoreException(rolledBack: true);
      expect(
        restoreRolledBack.userMessage,
        contains('Seus dados anteriores foram preservados'),
      );
      expect(restoreRolledBack.rolledBack, isTrue);

      const restoreNoRollback = BackupRestoreException(rolledBack: false);
      expect(restoreNoRollback.rolledBack, isFalse);
      expect(
        restoreNoRollback.userMessage,
        'Não foi possível restaurar o backup.',
      );
    });
  });
}
