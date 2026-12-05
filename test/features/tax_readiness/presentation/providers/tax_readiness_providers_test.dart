import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<TaxReadinessReport> waitForReport(
    ProviderContainer container,
    int year,
    bool Function(TaxReadinessReport report) predicate,
  ) async {
    final completer = Completer<TaxReadinessReport>();
    final sub = container.listen<AsyncValue<TaxReadinessReport>>(
      taxReadinessAuditProvider(year),
      (prev, next) {
        final value = next.value;
        if (!next.isLoading &&
            value != null &&
            predicate(value) &&
            !completer.isCompleted) {
          completer.complete(value);
        }
      },
      fireImmediately: true,
    );
    addTearDown(sub.close);
    return completer.future.timeout(const Duration(seconds: 5));
  }

  test(
    'reactively updates TaxReadinessReport on expense mutation and receipt '
    'attachment',
    () async {
      final existingFiles = <String>{'/receipts/valid.jpg'};
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          receiptFileExistsCheckerProvider.overrideWithValue(
            (path) async => existingFiles.contains(path),
          ),
          taxReadinessClockProvider.overrideWithValue(
            () => DateTime(2025, 12, 31),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider alive across reactive updates.
      final keepAlive = container.listen(
        taxReadinessAuditProvider(2025),
        (_, _) {},
      );
      addTearDown(keepAlive.close);

      // 1. Initially empty.
      final initial = await waitForReport(container, 2025, (r) => r.isEmpty);
      expect(initial.isEmpty, isTrue);
      expect(initial.score, 100);

      // 2. Insert Saúde expense missing receipt, CNPJ, and beneficiario.
      final date = DateTime(2025, 6, 15);
      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'exp-1',
          date: date,
          category: 'saude',
          amountInCents: 30000,
          description: 'Consulta',
          createdAt: date,
        ),
      );

      final afterInsert = await waitForReport(
        container,
        2025,
        (r) => r.evaluatedExpenseCount == 1,
      );
      expect(afterInsert.missingReceipts, hasLength(1));
      expect(afterInsert.missingProviderInfo, hasLength(1));
      expect(afterInsert.isReady, isFalse);
      expect(afterInsert.score, lessThan(100));

      // 3. Attach a receipt -> missingReceipts resolves reactively.
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'rec-1',
          expenseId: 'exp-1',
          localPath: '/receipts/valid.jpg',
          createdAt: date,
        ),
      );

      final afterReceipt = await waitForReport(
        container,
        2025,
        (r) => r.missingReceipts.isEmpty && r.evaluatedExpenseCount == 1,
      );
      expect(afterReceipt.missingReceipts, isEmpty);
      expect(afterReceipt.missingProviderInfo, hasLength(1));
      expect(afterReceipt.score, greaterThan(afterInsert.score));

      // 4. Update expense with CNPJ and beneficiario -> 100% ready!
      await db.expenseDao.updateExpense(
        ExpensesCompanion(
          id: const Value('exp-1'),
          date: Value(date),
          category: const Value('saude'),
          amountInCents: const Value(30000),
          description: const Value('Consulta'),
          cnpj: const Value('12.345.678/0001-90'),
          beneficiario: const Value('Clínica Saúde'),
          origem: const Value('MANUAL'),
          createdAt: Value(date),
        ),
      );

      final afterFix = await waitForReport(
        container,
        2025,
        (r) => r.isReady,
      );
      expect(afterFix.score, 100);
      expect(afterFix.totalIssues, 0);
      expect(afterFix.isReady, isTrue);
    },
  );

  test('deduplicates filesystem checks across expenses sharing a path',
      () async {
    final checkedPaths = <String>[];
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFileExistsCheckerProvider.overrideWithValue((path) async {
          checkedPaths.add(path);
          return true;
        }),
        taxReadinessClockProvider.overrideWithValue(
          () => DateTime(2025, 12, 31),
        ),
      ],
    );
    addTearDown(container.dispose);

    final date = DateTime(2025, 4, 10);
    await db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: 'e1',
        date: date,
        category: 'livroCaixa',
        amountInCents: 10000,
        description: 'Despesa 1',
        receiptPath: const Value('/shared/receipt.jpg'),
        createdAt: date,
      ),
    );
    await db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: 'e2',
        date: DateTime(2025, 4, 11),
        category: 'livroCaixa',
        amountInCents: 20000,
        description: 'Despesa 2',
        receiptPath: const Value('/shared/receipt.jpg'),
        createdAt: date,
      ),
    );

    final report = await waitForReport(
      container,
      2025,
      (r) => r.evaluatedExpenseCount == 2,
    );
    expect(report.evaluatedExpenseCount, 2);
    expect(report.missingReceipts, isEmpty);
    expect(checkedPaths, ['/shared/receipt.jpg']);
  });
}
