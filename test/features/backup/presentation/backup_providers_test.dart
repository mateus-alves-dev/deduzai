import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockBackupShareAdapter extends Mock implements BackupShareAdapter {}

class MockBackupFilePickerAdapter extends Mock
    implements BackupFilePickerAdapter {}

class MockNotificationScheduler extends Mock implements NotificationScheduler {}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late Directory rootDir;
  late Directory docsDir;
  late Directory tempDir;
  late MockBackupShareAdapter mockShare;
  late MockBackupFilePickerAdapter mockPicker;
  late MockNotificationScheduler mockScheduler;

  setUp(() async {
    rootDir = await Directory.systemTemp.createTemp('backup_providers_test_');
    docsDir = await Directory(p.join(rootDir.path, 'docs')).create();
    tempDir = await Directory(p.join(rootDir.path, 'temp')).create();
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
  });

  tearDown(() async {
    if (rootDir.existsSync()) {
      await rootDir.delete(recursive: true);
    }
  });

  ProviderContainer createContainer({
    required Directory targetDocsDir,
    DateTime? fixedNow,
  }) {
    final service = BackupService(
      storageHelper: ReceiptStorageHelper(
        documentsDirectoryProvider: () async => targetDocsDir,
      ),
      tempDirectoryProvider: () async => tempDir,
      appVersionProvider: () async => '0.1.0+1',
      nowProvider: () => fixedNow ?? DateTime(2026, 12, 4, 22, 15),
    );

    return ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final dbFile = File(
            p.join(targetDocsDir.path, ReceiptStorageHelper.databaseFileName),
          );
          final db = AppDatabase.forTesting(NativeDatabase(dbFile));
          ref.onDispose(db.close);
          return db;
        }),
        backupServiceProvider.overrideWithValue(service),
        backupShareAdapterProvider.overrideWithValue(mockShare),
        backupFilePickerAdapterProvider.overrideWithValue(mockPicker),
        notificationSchedulerProvider.overrideWithValue(mockScheduler),
      ],
    );
  }

  group('backup_providers', () {
    test('lastBackupAtProvider returns null when never backed up', () async {
      final container = createContainer(targetDocsDir: docsDir);
      addTearDown(container.dispose);

      final lastBackup = await container.read(lastBackupAtProvider.future);
      expect(lastBackup, isNull);
    });

    test(
      'createAndShareBackup shares zip, persists last_backup_at, and '
      'updates lastBackupAtProvider',
      () async {
        final fixedNow = DateTime(2026, 12, 4, 22, 15);
        final container = createContainer(
          targetDocsDir: docsDir,
          fixedNow: fixedNow,
        );
        addTearDown(container.dispose);

        final controller = container.read(backupControllerProvider.notifier);
        final result = await controller.createAndShareBackup();

        expect(File(result.archivePath).existsSync(), isTrue);
        expect(
          container.read(backupControllerProvider),
          BackupOperationState.idle,
        );

        verify(
          () => mockShare.shareBackupFile(
            filePath: result.archivePath,
            subject: 'Backup DeduzAí',
          ),
        ).called(1);

        final savedAt = await container.read(lastBackupAtProvider.future);
        expect(savedAt, isNotNull);
        expect(savedAt!.toUtc(), fixedNow.toUtc());
      },
    );

    test('pickAndInspectBackup returns null when user cancels picker',
        () async {
      when(() => mockPicker.pickBackupZipPath()).thenAnswer((_) async => null);

      final container = createContainer(targetDocsDir: docsDir);
      addTearDown(container.dispose);

      final staged = await container
          .read(backupControllerProvider.notifier)
          .pickAndInspectBackup();

      expect(staged, isNull);
      expect(
        container.read(backupControllerProvider),
        BackupOperationState.idle,
      );
    });

    test(
      'cancelStagedRestore discards staging directory and clears picker temp',
      () async {
        final container = createContainer(targetDocsDir: docsDir);
        addTearDown(container.dispose);

        final controller = container.read(backupControllerProvider.notifier);
        final created = await controller.createAndShareBackup();

        when(
          () => mockPicker.pickBackupZipPath(),
        ).thenAnswer((_) async => created.archivePath);

        final staged = await controller.pickAndInspectBackup();
        expect(staged, isNotNull);
        expect(Directory(staged!.stagingDirPath).existsSync(), isTrue);

        await controller.cancelStagedRestore(staged);
        expect(Directory(staged.stagingDirPath).existsSync(), isFalse);
        verify(() => mockPicker.clearTemporaryFiles()).called(1);
      },
    );

    test(
      'confirmAndRestore replaces DB, refreshes theme/reminder providers, '
      'and calls notificationScheduler.scheduleAll()',
      () async {
        // 1. Seed Device A with dark theme, weekly reminder, and an expense.
        final sourceDocs = await Directory(
          p.join(rootDir.path, 'source_docs'),
        ).create();
        final sourceContainer = createContainer(targetDocsDir: sourceDocs);
        addTearDown(sourceContainer.dispose);

        final sourceDb = sourceContainer.read(databaseProvider);
        final now = DateTime(2026, 6, 10);
        await sourceDb.into(sourceDb.expenses).insert(
              ExpensesCompanion.insert(
                id: 'exp-restored',
                date: now,
                category: 'saude',
                amountInCents: 50000,
                description: 'Consulta restaurada',
                createdAt: now,
              ),
            );
        await sourceDb.appSettingsDao.setValue(
          AppSettingsKeys.themeMode,
          'dark',
        );
        await sourceDb.appSettingsDao.setValue(
          AppSettingsKeys.reminderFrequency,
          ReminderFrequency.weekly.name,
        );

        final backup = await sourceContainer
            .read(backupControllerProvider.notifier)
            .createAndShareBackup();

        // 2. Seed Device B with light theme and daily reminder.
        final targetContainer = createContainer(targetDocsDir: docsDir);
        addTearDown(targetContainer.dispose);

        final targetSettings = targetContainer.read(appSettingsDaoProvider);
        await targetSettings.setValue(AppSettingsKeys.themeMode, 'light');
        await targetSettings.setValue(
          AppSettingsKeys.reminderFrequency,
          ReminderFrequency.daily.name,
        );

        expect(
          await targetContainer.read(themeModeProvider.future),
          ThemeMode.light,
        );
        expect(
          await targetContainer.read(reminderFrequencyProvider.future),
          ReminderFrequency.daily,
        );

        // 3. Pick, inspect, and restore backup on Device B.
        when(
          () => mockPicker.pickBackupZipPath(),
        ).thenAnswer((_) async => backup.archivePath);

        final targetController = targetContainer.read(
          backupControllerProvider.notifier,
        );
        final staged = await targetController.pickAndInspectBackup();
        expect(staged, isNotNull);

        await targetController.confirmAndRestore(staged!);

        // 4. Verify live providers & database reflect restored state and
        //    notificationScheduler.scheduleAll() was triggered.
        final restoredDb = targetContainer.read(databaseProvider);
        final expenses = await restoredDb.select(restoredDb.expenses).get();
        expect(expenses.map((e) => e.id).toList(), ['exp-restored']);

        expect(
          await targetContainer.read(themeModeProvider.future),
          ThemeMode.dark,
        );
        expect(
          await targetContainer.read(reminderFrequencyProvider.future),
          ReminderFrequency.weekly,
        );

        verify(() => mockScheduler.scheduleAll()).called(1);
        verify(() => mockPicker.clearTemporaryFiles()).called(1);
        expect(
          targetContainer.read(backupControllerProvider),
          BackupOperationState.idle,
        );
      },
    );
  });
}
