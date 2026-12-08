import 'dart:convert';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/domain/models/relationship.dart';
import 'package:deduzai/features/accountant_sync/domain/models/outbox_item.dart';
import 'package:deduzai/features/accountant_sync/domain/sync_outbox_enqueuer.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/dependents/domain/dependent_service.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Directory tempDir;
  late File sampleReceipt;
  late DateTime fixedNow;
  late _MockNotificationScheduler mockScheduler;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fixedNow = DateTime(2026, 6, 15, 10, 30);
    mockScheduler = _MockNotificationScheduler();
    when(() => mockScheduler.scheduleAll()).thenAnswer((_) async {});

    tempDir = await Directory.systemTemp.createTemp('sync_outbox_hooks_');
    sampleReceipt = await File(
      '${tempDir.path}/receipt.jpg',
    ).writeAsBytes([1, 2, 3, 4, 5]);

    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        monthlyCheckinClockProvider.overrideWithValue(() => fixedNow),
        notificationSchedulerProvider.overrideWithValue(mockScheduler),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> setLinkStatus({
    required String status,
    String? activeAccountantId = 'acc-1',
  }) {
    return db.accountantLinkDao.upsertState(
      AccountantLinkStateCompanion.insert(
        clientUid: const Value('client-uid-1'),
        activeAccountantId: Value(activeAccountantId),
        accountantName: const Value('Silva Contabilidade'),
        status: Value(status),
      ),
    );
  }

  Future<void> runAllMutations() async {
    final expenseService = container.read(expenseServiceProvider);
    final dependentService = container.read(dependentServiceProvider);
    final checkinController = container.read(
      monthlyCheckinControllerProvider.notifier,
    );

    final dependentId = await dependentService.create(
      name: 'Maria',
      relationship: Relationship.filho,
      birthDate: DateTime(2018, 4, 10),
    );
    final createdDependent = (await db.dependentsDao.getById(dependentId))!;
    await dependentService.update(
      existing: createdDependent,
      name: 'Maria Clara',
    );
    await dependentService.softDelete(dependentId);

    await expenseService.createExpense(
      date: DateTime(2026, 5, 10),
      category: DeductionCategory.saude,
      amountInCents: 25000,
      description: 'Consulta médica',
      beneficiario: 'Clínica Vida',
      cnpj: '11222333000181',
      origem: ExpenseOrigem.ocr,
      imagePath: sampleReceipt.path,
      ocrStatus: OcrStatus.success,
    );
    final createdExpense = (await db.expenseDao.getAll()).single;
    await expenseService.updateExpense(
      existing: createdExpense,
      date: DateTime(2026, 5, 11),
      category: DeductionCategory.saude,
      amountInCents: 30000,
      description: 'Consulta atualizada',
      beneficiario: 'Clínica Vida',
      cnpj: '11222333000181',
      dependentId: dependentId,
    );
    await expenseService.attachReceipt(
      expenseId: createdExpense.id,
      imagePath: sampleReceipt.path,
      mimeType: 'application/pdf',
      ocrStatus: OcrStatus.partial,
    );
    await expenseService.deleteExpense(createdExpense.id);

    await checkinController.completeMonth(year: 2026, month: 5);
    await checkinController.reopenMonth(year: 2026, month: 5);

    await container.read(grossIncomeUpdaterProvider(2026)).update(12000000);
    await container.read(grossIncomeUpdaterProvider(2026)).update(null);
  }

  group('Sync outbox hooks', () {
    test(
      'unlinked mode creates zero sync_outbox rows across all mutations',
      () async {
        await runAllMutations();
        expect(await db.syncOutboxDao.getAll(), isEmpty);

        // Explicit unlinked and in-progress linking rows also stay unqueued.
        await setLinkStatus(
          status: AccountantLinkStatusValues.unlinked,
          activeAccountantId: null,
        );
        await runAllMutations();
        expect(await db.syncOutboxDao.getAll(), isEmpty);

        await setLinkStatus(status: AccountantLinkStatusValues.linking);
        await runAllMutations();
        expect(await db.syncOutboxDao.getAll(), isEmpty);
      },
    );

    test(
      'linked mode enqueues coalesced outbox entries for all synced entities',
      () async {
        await setLinkStatus(status: AccountantLinkStatusValues.linked);

        final expenseService = container.read(expenseServiceProvider);
        final dependentService = container.read(dependentServiceProvider);
        final checkinController = container.read(
          monthlyCheckinControllerProvider.notifier,
        );

        // 1. Dependent create -> update twice -> verify single coalesced row.
        final dependentId = await dependentService.create(
          name: 'Lucas',
          relationship: Relationship.filho,
          birthDate: DateTime(2016, 8, 20),
        );
        final dep1 = (await db.dependentsDao.getById(dependentId))!;
        await dependentService.update(existing: dep1, name: 'Lucas A.');
        final dep2 = (await db.dependentsDao.getById(dependentId))!;
        await dependentService.update(
          existing: dep2,
          name: 'Lucas Andrade',
          relationship: Relationship.enteado,
        );

        // 2. Expense create with receipt -> update twice -> verify coalesced.
        await expenseService.createExpense(
          date: DateTime(2026, 4, 15),
          category: DeductionCategory.educacao,
          amountInCents: 100000,
          description: 'Mensalidade abril',
          beneficiario: 'Colégio Horizonte',
          cnpj: '11222333000181',
          dependentId: dependentId,
          origem: ExpenseOrigem.ocr,
          imagePath: sampleReceipt.path,
          ocrStatus: OcrStatus.success,
        );
        final exp1 = (await db.expenseDao.getAll()).single;
        await expenseService.updateExpense(
          existing: exp1,
          date: exp1.date,
          category: DeductionCategory.educacao,
          amountInCents: 110000,
          description: 'Mensalidade edit 1',
          beneficiario: exp1.beneficiario,
          cnpj: exp1.cnpj,
          dependentId: dependentId,
        );
        final exp2 = (await db.expenseDao.getAll()).single;
        await expenseService.updateExpense(
          existing: exp2,
          date: exp2.date,
          category: DeductionCategory.educacao,
          amountInCents: 125000,
          description: 'Mensalidade final',
          beneficiario: exp2.beneficiario,
          cnpj: exp2.cnpj,
          dependentId: dependentId,
        );

        // 3. Monthly check-in upsert and delete (plus coalesced reopen).
        await checkinController.completeMonth(year: 2026, month: 3);
        await checkinController.confirmNoExpenses(year: 2026, month: 3);
        await checkinController.completeMonth(year: 2026, month: 4);
        await checkinController.reopenMonth(year: 2026, month: 4);

        // 4. Gross income across years, clearing 2025.
        await container.read(grossIncomeUpdaterProvider(2025)).update(9000000);
        await container.read(grossIncomeUpdaterProvider(2026)).update(15000000);
        await container.read(grossIncomeUpdaterProvider(2025)).update(null);

        final rows = await db.syncOutboxDao.getAll();
        expect(
          rows.map((r) => r.entityType).toSet(),
          {
            OutboxEntityType.dependent.value,
            OutboxEntityType.expense.value,
            OutboxEntityType.receipt.value,
            OutboxEntityType.monthlyCheckin.value,
            OutboxEntityType.taxProfile.value,
          },
        );

        // Dependent coalesced to 1 row.
        final depRows = rows
            .where((r) => r.entityType == OutboxEntityType.dependent.value)
            .toList();
        expect(depRows, hasLength(1));
        expect(depRows.single.entityId, dependentId);
        expect(depRows.single.operation, OutboxOperation.upsert.value);
        final depPayload =
            jsonDecode(depRows.single.payloadJson) as Map<String, dynamic>;
        expect(depPayload['name'], 'Lucas Andrade');
        expect(depPayload['relationship'], Relationship.enteado.value);
        expect(depPayload['deletedAt'], isNull);

        // Expense coalesced to 1 row with latest values.
        final expRows = rows
            .where((r) => r.entityType == OutboxEntityType.expense.value)
            .toList();
        expect(expRows, hasLength(1));
        expect(expRows.single.entityId, exp1.id);
        expect(expRows.single.operation, OutboxOperation.upsert.value);
        final expPayload =
            jsonDecode(expRows.single.payloadJson) as Map<String, dynamic>;
        expect(expPayload['fiscalYear'], 2026);
        expect(expPayload['amountInCents'], 125000);
        expect(expPayload['description'], 'Mensalidade final');
        expect(expPayload['dependentId'], dependentId);
        expect(expPayload['updatedAt'], isNotNull);
        expect(expPayload['deletedAt'], isNull);

        // Receipt row matches attached file.
        final receiptRows = rows
            .where((r) => r.entityType == OutboxEntityType.receipt.value)
            .toList();
        expect(receiptRows, hasLength(1));
        final receiptPayload =
            jsonDecode(receiptRows.single.payloadJson) as Map<String, dynamic>;
        expect(receiptPayload['expenseId'], exp1.id);
        expect(receiptPayload['localPath'], sampleReceipt.path);
        expect(receiptPayload['mimeType'], 'image/jpeg');
        expect(receiptPayload['tamanhoBytes'], 5);
        expect(receiptPayload['ocrStatus'], OcrStatus.success.name);

        // Monthly check-in rows: 2026-03 upserted, 2026-04 deleted.
        final checkinRows = rows
            .where((r) => r.entityType == OutboxEntityType.monthlyCheckin.value)
            .toList();
        expect(checkinRows, hasLength(2));
        final marchRow = checkinRows.firstWhere((r) => r.entityId == '2026-03');
        expect(marchRow.operation, OutboxOperation.upsert.value);
        final marchPayload =
            jsonDecode(marchRow.payloadJson) as Map<String, dynamic>;
        expect(marchPayload['year'], 2026);
        expect(marchPayload['month'], 3);
        expect(marchPayload['outcome'], 'no_expenses');
        final aprilRow = checkinRows.firstWhere((r) => r.entityId == '2026-04');
        expect(aprilRow.operation, OutboxOperation.delete.value);
        expect(aprilRow.payloadJson, '{}');

        // Tax profile coalesced to latest map with cleared 2025 omitted.
        final taxRows = rows
            .where((r) => r.entityType == OutboxEntityType.taxProfile.value)
            .toList();
        expect(taxRows, hasLength(1));
        expect(taxRows.single.entityId, 'tax_profile');
        final taxPayload =
            jsonDecode(taxRows.single.payloadJson) as Map<String, dynamic>;
        expect(
          taxPayload['grossIncomeByYear'],
          {'2026': 15000000},
        );
      },
    );

    test(
      'soft-deleting expense and dependent enqueues deletedAt timestamp',
      () async {
        await setLinkStatus(status: AccountantLinkStatusValues.linked);

        final expenseService = container.read(expenseServiceProvider);
        final dependentService = container.read(dependentServiceProvider);

        final depId = await dependentService.create(
          name: 'Ana',
          relationship: Relationship.conjuge,
          birthDate: DateTime(1990, 2, 14),
        );
        await dependentService.softDelete(depId);

        await expenseService.createExpense(
          date: DateTime(2026, 3, 20),
          category: DeductionCategory.saude,
          amountInCents: 45000,
          description: 'Exame',
        );
        final exp = (await db.expenseDao.getAll()).single;
        await expenseService.deleteExpense(exp.id);

        final rows = await db.syncOutboxDao.getAll();
        final expRow = rows.firstWhere(
          (r) => r.entityType == OutboxEntityType.expense.value,
        );
        expect(expRow.operation, OutboxOperation.upsert.value);
        final expPayload =
            jsonDecode(expRow.payloadJson) as Map<String, dynamic>;
        expect(expPayload['deletedAt'], isNotNull);

        final depRow = rows.firstWhere(
          (r) => r.entityType == OutboxEntityType.dependent.value,
        );
        expect(depRow.operation, OutboxOperation.upsert.value);
        final depPayload =
            jsonDecode(depRow.payloadJson) as Map<String, dynamic>;
        expect(depPayload['deletedAt'], isNotNull);
      },
    );

    test(
      'updating expense marks needs_fix review as localResubmitted only',
      () async {
        await setLinkStatus(status: AccountantLinkStatusValues.linked);

        final expenseService = container.read(expenseServiceProvider);

        await expenseService.createExpense(
          date: DateTime(2026, 5),
          category: DeductionCategory.saude,
          amountInCents: 20000,
          description: 'Fisioterapia',
        );
        await expenseService.createExpense(
          date: DateTime(2026, 5, 2),
          category: DeductionCategory.educacao,
          amountInCents: 80000,
          description: 'Curso',
        );
        final expenses = await db.expenseDao.getAll();
        final needsFixExpense = expenses.firstWhere(
          (e) => e.description == 'Fisioterapia',
        );
        final approvedExpense = expenses.firstWhere(
          (e) => e.description == 'Curso',
        );

        await db.expenseReviewDao.upsertReview(
          expenseId: needsFixExpense.id,
          accountantId: 'acc-1',
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          reviewedAt: fixedNow,
        );
        await db.expenseReviewDao.upsertReview(
          expenseId: approvedExpense.id,
          accountantId: 'acc-1',
          status: ExpenseReviewStatusValues.approved,
          reviewedAt: fixedNow,
        );

        await expenseService.updateExpense(
          existing: needsFixExpense,
          date: needsFixExpense.date,
          category: DeductionCategory.saude,
          amountInCents: needsFixExpense.amountInCents,
          description: needsFixExpense.description,
          cnpj: '11222333000181',
        );
        await expenseService.updateExpense(
          existing: approvedExpense,
          date: approvedExpense.date,
          category: DeductionCategory.educacao,
          amountInCents: 82000,
          description: 'Curso atualizado',
        );

        final needsFixReview = await db.expenseReviewDao.getByExpenseId(
          needsFixExpense.id,
        );
        final approvedReview = await db.expenseReviewDao.getByExpenseId(
          approvedExpense.id,
        );
        expect(needsFixReview?.localResubmitted, isTrue);
        expect(approvedReview?.localResubmitted, isFalse);
      },
    );

    test(
      'auth_expired preserves queuing and failed receipt rolls back outbox',
      () async {
        await setLinkStatus(status: AccountantLinkStatusValues.authExpired);

        final expenseService = container.read(expenseServiceProvider);
        await expectLater(
          expenseService.createExpense(
            date: DateTime(2026, 5, 10),
            category: DeductionCategory.saude,
            amountInCents: 15000,
            description: 'Sem arquivo',
            imagePath: '${tempDir.path}/does_not_exist.jpg',
          ),
          throwsA(isA<FileSystemException>()),
        );
        expect(await db.expenseDao.getAll(), isEmpty);
        expect(await db.syncOutboxDao.getAll(), isEmpty);

        await expenseService.createExpense(
          date: DateTime(2026, 5, 10),
          category: DeductionCategory.saude,
          amountInCents: 15000,
          description: 'Enfileirado com sessão expirada',
        );
        final rows = await db.syncOutboxDao.getAll();
        expect(rows, hasLength(1));
        expect(rows.single.entityType, OutboxEntityType.expense.value);
      },
    );

    test(
      'syncOutboxEnqueuerProvider ignores non-income app_settings keys',
      () async {
        await setLinkStatus(status: AccountantLinkStatusValues.linked);

        await db.appSettingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'true',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.grossAnnualIncome(2026),
          '18000000',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.grossAnnualIncome(2025),
          '0',
        );

        await container
            .read(syncOutboxEnqueuerProvider)
            .enqueueTaxProfileFromDao(db.appSettingsDao, now: fixedNow);

        final rows = await db.syncOutboxDao.getAll();
        expect(rows, hasLength(1));
        final payload =
            jsonDecode(rows.single.payloadJson) as Map<String, dynamic>;
        expect(payload['grossIncomeByYear'], {'2026': 18000000});
      },
    );
  });
}
