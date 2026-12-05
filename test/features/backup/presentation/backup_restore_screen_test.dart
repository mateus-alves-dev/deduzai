import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/backup/presentation/screens/backup_restore_screen.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBackupService extends Mock implements BackupService {}

class MockBackupShareAdapter extends Mock implements BackupShareAdapter {}

class MockBackupFilePickerAdapter extends Mock
    implements BackupFilePickerAdapter {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

class FakeAppDatabase extends Fake implements AppDatabase {
  @override
  int get schemaVersion => 11;
}

class FakeStagedBackup extends Fake implements StagedBackup {}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    registerFallbackValue(FakeAppDatabase());
    registerFallbackValue(FakeStagedBackup());
  });

  late MockBackupService mockService;
  late MockBackupShareAdapter mockShare;
  late MockBackupFilePickerAdapter mockPicker;
  late MockNotificationScheduler mockScheduler;

  BackupManifest sampleManifest({DateTime? createdAt}) => BackupManifest(
    formatVersion: kCurrentBackupFormatVersion,
    appVersion: '0.1.0+1',
    schemaVersion: 11,
    createdAt: createdAt ?? DateTime.utc(2026, 12, 4, 22, 15),
    counts: const BackupCounts(
      expenses: 12,
      archivedExpenses: 2,
      receipts: 9,
      dependents: 1,
      recurringExpenses: 3,
    ),
    database: const BackupFileEntry(
      entry: 'deduzai.db',
      sizeBytes: 65536,
      sha256: 'abc',
    ),
    receipts: const [],
  );

  StagedBackup sampleStaged({DateTime? createdAt}) {
    final manifest = sampleManifest(createdAt: createdAt);
    return StagedBackup(
      stagingDirPath: '/tmp/staged',
      databaseFilePath: '/tmp/staged/deduzai.db',
      receiptsDirPath: '/tmp/staged/receipts',
      manifest: manifest,
      preview: RestorePreview.fromManifest(manifest),
    );
  }

  setUp(() {
    mockService = MockBackupService();
    mockShare = MockBackupShareAdapter();
    mockPicker = MockBackupFilePickerAdapter();
    mockScheduler = MockNotificationScheduler();

    when(
      () => mockShare.shareBackupFile(
        filePath: any(named: 'filePath'),
        subject: any(named: 'subject'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockPicker.clearTemporaryFiles()).thenAnswer((_) async {});
    when(() => mockScheduler.scheduleAll()).thenAnswer((_) async {});
    when(() => mockService.discardStagedBackup(any())).thenAnswer((_) async {});
  });

  Widget buildSubject({
    required AppDatabase db,
    DateTime? lastBackupAtOverride,
    bool overrideLastBackup = false,
  }) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) {
          ref.onDispose(db.close);
          return db;
        }),
        backupServiceProvider.overrideWithValue(mockService),
        backupShareAdapterProvider.overrideWithValue(mockShare),
        backupFilePickerAdapterProvider.overrideWithValue(mockPicker),
        notificationSchedulerProvider.overrideWithValue(mockScheduler),
        if (overrideLastBackup)
          lastBackupAtProvider.overrideWith(
            (ref) async => lastBackupAtOverride,
          ),
      ],
      child: const MaterialApp(home: BackupRestoreScreen()),
    );
  }

  group('BackupRestoreScreen', () {
    testWidgets(
      'displays empty status, 5-year retention card, and primary actions',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        await tester.pumpWidget(
          buildSubject(db: db, overrideLastBackup: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Backup e restauração'), findsOneWidget);
        expect(find.text('Nenhum backup realizado'), findsOneWidget);
        expect(find.textContaining('5 anos'), findsWidgets);
        expect(find.text('Criar backup'), findsOneWidget);
        expect(find.text('Restaurar backup'), findsOneWidget);
      },
    );

    testWidgets(
      'displays unencrypted backup archive privacy notice before exporting',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        await tester.pumpWidget(
          buildSubject(db: db, overrideLastBackup: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aviso de privacidade do backup'), findsOneWidget);
        expect(
          find.textContaining('não é criptografado nem protegido por senha'),
          findsOneWidget,
        );
        expect(
          find.textContaining('dados fiscais e comprovantes sensíveis'),
          findsOneWidget,
        );
        expect(
          find.textContaining('local privado e confiável'),
          findsOneWidget,
        );
        expect(
          find.textContaining('canais públicos ou compartilhados'),
          findsOneWidget,
        );
      },
    );

    testWidgets('displays formatted last backup timestamp when present', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final localDate = DateTime(2026, 12, 4, 19, 30);

      await tester.pumpWidget(
        buildSubject(
          db: db,
          overrideLastBackup: true,
          lastBackupAtOverride: localDate,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Último backup em 04/12/2026 às 19:30'),
        findsOneWidget,
      );
    });

    testWidgets(
      'shows missing-receipt warning SnackBar when receipts missing',
      (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final manifest = sampleManifest();
      when(() => mockService.createBackup(any())).thenAnswer(
        (_) async => BackupResult(
          archivePath: '/tmp/deduzai_backup.zip',
          fileName: 'deduzai_backup.zip',
          manifest: manifest,
          sizeBytes: 1024,
          missingReceiptsCount: 2,
        ),
      );

      await tester.pumpWidget(buildSubject(db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Criar backup'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('2 comprovantes não foram encontrados'),
        findsOneWidget,
      );
    });

    testWidgets(
      'shows restore preview dialog and discards staged files on Cancelar',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final staged = sampleStaged(createdAt: DateTime(2026, 12, 4, 19, 30));

        when(
          () => mockPicker.pickBackupZipPath(),
        ).thenAnswer((_) async => '/tmp/backup.zip');
        when(
          () => mockService.inspectBackup(
            zipPath: '/tmp/backup.zip',
            maxSupportedSchemaVersion: any(named: 'maxSupportedSchemaVersion'),
          ),
        ).thenAnswer((_) async => staged);

        await tester.pumpWidget(buildSubject(db: db));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Restaurar backup'));
        await tester.pumpAndSettle();

        expect(find.text('Restaurar backup?'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(
          find.text(
            'Os dados atuais deste dispositivo serão substituídos pelos '
            'dados do backup.',
          ),
          findsOneWidget,
        );
        expect(find.text('Cancelar'), findsOneWidget);
        expect(find.text('Restaurar'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        verify(() => mockService.discardStagedBackup(staged)).called(1);
        verifyNever(
          () => mockService.restoreBackup(
            staged: any(named: 'staged'),
            currentDb: any(named: 'currentDb'),
            reopenDatabase: any(named: 'reopenDatabase'),
            onRollbackReopen: any(named: 'onRollbackReopen'),
          ),
        );
      },
    );

    testWidgets(
      'shows non-dismissible progress overlay during restore and success '
      'SnackBar on completion',
      (tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final staged = sampleStaged();
        final restoreCompleter = Completer<void>();

        when(
          () => mockPicker.pickBackupZipPath(),
        ).thenAnswer((_) async => '/tmp/backup.zip');
        when(
          () => mockService.inspectBackup(
            zipPath: '/tmp/backup.zip',
            maxSupportedSchemaVersion: any(named: 'maxSupportedSchemaVersion'),
          ),
        ).thenAnswer((_) async => staged);
        when(
          () => mockService.restoreBackup(
            staged: staged,
            currentDb: any(named: 'currentDb'),
            reopenDatabase: any(named: 'reopenDatabase'),
            onRollbackReopen: any(named: 'onRollbackReopen'),
          ),
        ).thenAnswer((_) => restoreCompleter.future);

        await tester.pumpWidget(buildSubject(db: db));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Restaurar backup'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Restaurar'));
        await tester.pump();

        // Non-dismissible progress indicator visible while restore is running.
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Restaurando backup...'), findsOneWidget);

        restoreCompleter.complete();
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Backup restaurado com sucesso.'), findsOneWidget);
      },
    );

    testWidgets('shows Brazilian Portuguese error SnackBar on invalid backup', (
      tester,
    ) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      when(
        () => mockPicker.pickBackupZipPath(),
      ).thenAnswer((_) async => '/tmp/corrupt.zip');
      when(
        () => mockService.inspectBackup(
          zipPath: '/tmp/corrupt.zip',
          maxSupportedSchemaVersion: any(named: 'maxSupportedSchemaVersion'),
        ),
      ).thenThrow(const BackupIntegrityException());

      await tester.pumpWidget(buildSubject(db: db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restaurar backup'));
      await tester.pumpAndSettle();

      expect(
        find.text('Falha na verificação de integridade do backup.'),
        findsOneWidget,
      );
    });
  });
}
