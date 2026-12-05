import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/features/dependents/domain/dependent_service.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_badge.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_form_sheet.dart';
import 'package:deduzai/features/expense_list/presentation/providers/expense_list_provider.dart';
import 'package:deduzai/features/expense_list/presentation/widgets/expense_list_tile.dart';
import 'package:deduzai/features/recurring_expenses/presentation/widgets/recurring_expense_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseDao extends Mock implements ExpenseDao {}

class _MockDependentService extends Mock implements DependentService {}

void main() {
  Dependent makeDependent({
    required String id,
    required String name,
    DateTime? deletedAt,
  }) => Dependent(
    id: id,
    name: name,
    relationship: 'FILHO',
    birthDate: DateTime(2016, 4, 10),
    createdAt: DateTime(2025),
    deletedAt: deletedAt,
  );

  Expense makeExpense({
    required String id,
    String? dependentId,
  }) => Expense(
    id: id,
    date: DateTime(2025, 5, 10),
    category: 'educacao',
    amountInCents: 120000,
    description: 'Mensalidade escolar',
    dependentId: dependentId,
    origem: 'MANUAL',
    createdAt: DateTime(2025, 5, 10),
  );

  RecurringExpense makeRecurring({
    required String id,
    String? dependentId,
  }) => RecurringExpense(
    id: id,
    description: 'Plano de Saúde',
    amountInCents: 65000,
    category: 'saude',
    frequency: 'MENSAL',
    referenceDate: DateTime(2025, 1, 10),
    nextDueDate: DateTime(2026, 12, 10),
    dependentId: dependentId,
    isActive: true,
    createdAt: DateTime(2025),
  );

  group('ExpenseListTile dependent badge', () {
    testWidgets('omits badge for Titular expense', (tester) async {
      final expense = makeExpense(id: 'exp-1');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseHasReceiptProvider('exp-1').overrideWithValue(
              const AsyncData(false),
            ),
            allDependentsMapProvider.overrideWith(
              (_) => Stream.value(const {}),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ExpenseListTile(expense: expense, onTap: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DependentBadge), findsNothing);
      expect(find.text('Titular'), findsNothing);
    });

    testWidgets('shows resolved dependent name badge for linked expense', (
      tester,
    ) async {
      final dep = makeDependent(id: 'dep-1', name: 'Lucas');
      final expense = makeExpense(id: 'exp-1', dependentId: 'dep-1');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseHasReceiptProvider('exp-1').overrideWithValue(
              const AsyncData(false),
            ),
            allDependentsMapProvider.overrideWith(
              (_) => Stream.value({dep.id: dep}),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ExpenseListTile(expense: expense, onTap: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DependentBadge), findsOneWidget);
      expect(find.text('Lucas'), findsOneWidget);
    });

    testWidgets(
      'shows "Dependente removido" fallback when dependentId cannot be '
      'resolved',
      (tester) async {
        final expense = makeExpense(id: 'exp-1', dependentId: 'dep-missing');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              expenseHasReceiptProvider('exp-1').overrideWithValue(
                const AsyncData(false),
              ),
              allDependentsMapProvider.overrideWith(
                (_) => Stream.value(const {}),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ExpenseListTile(expense: expense, onTap: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DependentBadge), findsOneWidget);
        expect(find.text('Dependente removido'), findsOneWidget);
      },
    );
  });

  group('RecurringExpenseTile dependent badge', () {
    testWidgets('omits badge for Titular template', (tester) async {
      final template = makeRecurring(id: 'rec-1');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allDependentsMapProvider.overrideWith(
              (_) => Stream.value(const {}),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: RecurringExpenseTile(template: template, onTap: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DependentBadge), findsNothing);
    });

    testWidgets('shows resolved dependent name badge for linked template', (
      tester,
    ) async {
      final dep = makeDependent(id: 'dep-2', name: 'Sofia');
      final template = makeRecurring(id: 'rec-1', dependentId: 'dep-2');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allDependentsMapProvider.overrideWith(
              (_) => Stream.value({dep.id: dep}),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: RecurringExpenseTile(template: template, onTap: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DependentBadge), findsOneWidget);
      expect(find.text('Sofia'), findsOneWidget);
    });
  });

  group('DependentFormSheet delete confirmation dialog', () {
    testWidgets(
      'warns about linked expenses count and historical preservation when '
      'countByDependentId > 0',
      (tester) async {
        final expenseDao = _MockExpenseDao();
        final dependentService = _MockDependentService();
        final dep = makeDependent(id: 'dep-1', name: 'Maria');

        when(
          () => expenseDao.countByDependentId('dep-1'),
        ).thenAnswer((_) async => 3);
        when(
          () => dependentService.softDelete('dep-1'),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              expenseDaoProvider.overrideWithValue(expenseDao),
              dependentServiceProvider.overrideWithValue(dependentService),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: DependentFormSheet(dependent: dep),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Remover dependente'));
        await tester.pumpAndSettle();

        expect(find.text('Remover dependente?'), findsOneWidget);
        expect(
          find.textContaining('possui 3 gastos vinculados'),
          findsOneWidget,
        );
        expect(
          find.textContaining('gastos históricos serão preservados'),
          findsOneWidget,
        );

        await tester.tap(find.text('Remover'));
        await tester.pumpAndSettle();

        verify(() => dependentService.softDelete('dep-1')).called(1);
      },
    );

    testWidgets(
      'omits linked expenses warning when countByDependentId == 0',
      (tester) async {
        final expenseDao = _MockExpenseDao();
        final dependentService = _MockDependentService();
        final dep = makeDependent(id: 'dep-2', name: 'João');

        when(
          () => expenseDao.countByDependentId('dep-2'),
        ).thenAnswer((_) async => 0);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              expenseDaoProvider.overrideWithValue(expenseDao),
              dependentServiceProvider.overrideWithValue(dependentService),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: DependentFormSheet(dependent: dep),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Remover dependente'));
        await tester.pumpAndSettle();

        expect(find.text('Remover dependente?'), findsOneWidget);
        expect(find.textContaining('gastos vinculados'), findsNothing);
        expect(find.textContaining('gasto vinculado'), findsNothing);
      },
    );
  });
}
