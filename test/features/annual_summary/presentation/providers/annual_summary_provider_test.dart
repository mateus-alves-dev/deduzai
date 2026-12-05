import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/dependents_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeAppSettingsDao extends Fake implements AppSettingsDao {
  final Map<String, String> _storage = {};

  @override
  Future<String?> getValue(String key) async => _storage[key];

  @override
  Future<void> setValue(String key, String value) async {
    _storage[key] = value;
  }
}

class _MockExpenseDao extends Mock implements ExpenseDao {}

class _MockDependentsDao extends Mock implements DependentsDao {}

Future<AnnualSummary> _waitForSummary(
  ProviderContainer container,
  int year,
  bool Function(AnnualSummary) predicate,
) async {
  final current = container.read(annualSummaryProvider(year)).value;
  if (current != null && predicate(current)) return current;

  final completer = Completer<AnnualSummary>();
  final sub = container.listen<AsyncValue<AnnualSummary>>(
    annualSummaryProvider(year),
    (_, next) {
      final value = next.value;
      if (value != null && predicate(value) && !completer.isCompleted) {
        completer.complete(value);
      }
    },
  );

  try {
    return await completer.future.timeout(const Duration(seconds: 5));
  } finally {
    sub.close();
  }
}

void main() {
  const year = 2025;

  test(
    'annualSummaryProvider reactively applies and clears PGBL cap '
    'when gross income is saved and cleared',
    () async {
      final settingsDao = _FakeAppSettingsDao();
      final expenseDao = _MockExpenseDao();
      final dependentsDao = _MockDependentsDao();

      final now = DateTime(year, 6, 15);
      final expenses = [
        Expense(
          id: 'pgbl-1',
          date: now,
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1500000, // R$ 15.000,00
          description: 'Aporte PGBL',
          origem: 'MANUAL',
          createdAt: now,
        ),
        Expense(
          id: 'saude-1',
          date: now,
          category: DeductionCategory.saude.name,
          amountInCents: 200000, // R$ 2.000,00
          description: 'Consulta',
          origem: 'MANUAL',
          createdAt: now,
        ),
      ];

      when(() => expenseDao.watchByYear(year)).thenAnswer(
        (_) => Stream<List<Expense>>.value(expenses),
      );
      when(dependentsDao.watchActiveCount).thenAnswer(
        (_) => Stream<int>.value(0),
      );
      when(dependentsDao.watchAllIncludingDeleted).thenAnswer(
        (_) => Stream<List<Dependent>>.value(const []),
      );

      final container = ProviderContainer(
        overrides: [
          appSettingsDaoProvider.overrideWithValue(settingsDao),
          expenseDaoProvider.overrideWithValue(expenseDao),
          dependentsDaoProvider.overrideWithValue(dependentsDao),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider subscribed throughout the test.
      final sub = container.listen(annualSummaryProvider(year), (_, _) {});
      addTearDown(sub.close);

      // 1. No gross income -> full R$ 15.000 PGBL + R$ 2.000 Saúde = R$ 17.000.
      final initial = await _waitForSummary(
        container,
        year,
        (s) => s.totalDeductibleInCents == 1700000,
      );
      final initialPgbl = initial.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(initialPgbl.capInCents, isNull);
      expect(initialPgbl.surplusInCents, isNull);

      // 2. Save gross income of R$ 100.000 -> 12% cap = R$ 12.000, surplus 3k.
      await container.read(grossIncomeUpdaterProvider(year)).update(10000000);
      final capped = await _waitForSummary(
        container,
        year,
        (s) => s.totalDeductibleInCents == 1400000,
      );
      final cappedPgbl = capped.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(cappedPgbl.capInCents, 1200000);
      expect(cappedPgbl.deductibleInCents, 1200000);
      expect(cappedPgbl.surplusInCents, 300000);

      // 3. Clear gross income -> cap and surplus are removed.
      await container.read(grossIncomeUpdaterProvider(year)).update(null);
      final cleared = await _waitForSummary(
        container,
        year,
        (s) => s.totalDeductibleInCents == 1700000,
      );
      final clearedPgbl = cleared.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(clearedPgbl.capInCents, isNull);
      expect(clearedPgbl.deductibleInCents, 1500000);
      expect(clearedPgbl.surplusInCents, isNull);
    },
  );

  test(
    'annualSummaryProvider resolves active and soft-deleted dependents into '
    'per-person education breakdowns',
    () async {
      final settingsDao = _FakeAppSettingsDao();
      final expenseDao = _MockExpenseDao();
      final dependentsDao = _MockDependentsDao();

      final now = DateTime(year, 6, 15);
      final depActive = Dependent(
        id: 'dep-1',
        name: 'Laura',
        relationship: 'filho',
        birthDate: DateTime(2017, 2, 10),
        createdAt: DateTime(2025),
      );
      final depDeleted = Dependent(
        id: 'dep-2',
        name: 'Rafael',
        relationship: 'filho',
        birthDate: DateTime(2015, 9, 5),
        createdAt: DateTime(2024),
        deletedAt: DateTime(2025, 5),
      );

      final expenses = [
        Expense(
          id: 'edu-titular',
          date: now,
          category: DeductionCategory.educacao.name,
          amountInCents: 400000,
          description: 'Pós-graduação',
          origem: 'MANUAL',
          createdAt: now,
        ),
        Expense(
          id: 'edu-laura',
          date: now,
          category: DeductionCategory.educacao.name,
          amountInCents: 200000,
          description: 'Escola Laura',
          dependentId: depActive.id,
          origem: 'MANUAL',
          createdAt: now,
        ),
        Expense(
          id: 'edu-rafael',
          date: now,
          category: DeductionCategory.educacao.name,
          amountInCents: 150000,
          description: 'Escola Rafael',
          dependentId: depDeleted.id,
          origem: 'MANUAL',
          createdAt: now,
        ),
      ];

      when(() => expenseDao.watchByYear(year)).thenAnswer(
        (_) => Stream<List<Expense>>.value(expenses),
      );
      when(dependentsDao.watchActiveCount).thenAnswer(
        (_) => Stream<int>.value(1),
      );
      when(dependentsDao.watchAllIncludingDeleted).thenAnswer(
        (_) => Stream<List<Dependent>>.value([depActive, depDeleted]),
      );

      final container = ProviderContainer(
        overrides: [
          appSettingsDaoProvider.overrideWithValue(settingsDao),
          expenseDaoProvider.overrideWithValue(expenseDao),
          dependentsDaoProvider.overrideWithValue(dependentsDao),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(annualSummaryProvider(year), (_, _) {});
      addTearDown(sub.close);

      final summary = await _waitForSummary(
        container,
        year,
        (s) => s.categories.any(
          (c) =>
              c.category == DeductionCategory.educacao &&
              c.personBreakdowns.any((p) => p.personName == 'Laura'),
        ),
      );

      final edu = summary.categories.firstWhere(
        (c) => c.category == DeductionCategory.educacao,
      );
      expect(
        edu.personBreakdowns.map((p) => p.displayLabel),
        ['Titular', 'Laura', 'Rafael (removido)'],
      );
      expect(edu.deductibleInCents, 356150 + 200000 + 150000);
      expect(edu.surplusInCents, 400000 - 356150);
    },
  );
}
