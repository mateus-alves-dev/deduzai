import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/recurring_expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:deduzai/features/expense_entry/presentation/providers/expense_form_provider.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/expense_form_screen.dart';
import 'package:deduzai/features/recurring_expenses/domain/recurring_expense_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseService extends Mock implements ExpenseService {}

class _MockRecurringExpenseService extends Mock
    implements RecurringExpenseService {}

class _MockRecurringExpenseDao extends Mock implements RecurringExpenseDao {}

void main() {
  setUpAll(() {
    registerFallbackValue(DeductionCategory.saude);
    registerFallbackValue(ExpenseOrigem.manual);
    registerFallbackValue(RecurrenceFrequency.mensal);
    registerFallbackValue(
      Expense(
        id: 'fallback',
        date: DateTime(2025),
        category: 'saude',
        amountInCents: 100,
        description: '',
        origem: 'MANUAL',
        createdAt: DateTime(2025),
      ),
    );
    registerFallbackValue(
      RecurringExpense(
        id: 'fallback',
        description: '',
        amountInCents: 100,
        category: 'saude',
        frequency: 'MENSAL',
        referenceDate: DateTime(2025),
        nextDueDate: DateTime(2025),
        isActive: true,
        createdAt: DateTime(2025),
      ),
    );
  });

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

  Widget buildApp({
    required _MockExpenseService expenseService,
    required _MockRecurringExpenseService recurringService,
    required _MockRecurringExpenseDao recurringDao,
    required List<Dependent> activeDependents,
    required Map<String, Dependent> allDependentsMap,
    String? expenseId,
    Expense? existingExpense,
  }) {
    final router = GoRouter(
      initialLocation: '/form',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Home')),
          routes: [
            GoRoute(
              path: 'form',
              builder: (_, _) => ExpenseFormScreen(expenseId: expenseId),
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        expenseServiceProvider.overrideWithValue(expenseService),
        recurringExpenseServiceProvider.overrideWithValue(recurringService),
        recurringExpenseDaoProvider.overrideWithValue(recurringDao),
        dependentListProvider.overrideWith(
          (_) => Stream.value(activeDependents),
        ),
        allDependentsMapProvider.overrideWith(
          (_) => Stream.value(allDependentsMap),
        ),
        expenseFormProvider(expenseId).overrideWith(
          (_) async => existingExpense,
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  group('ExpenseFormScreen dependent linking', () {
    testWidgets('creates standalone expense linked to selected dependent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final expenseService = _MockExpenseService();
      final recurringService = _MockRecurringExpenseService();
      final recurringDao = _MockRecurringExpenseDao();
      final dep = makeDependent(id: 'dep-1', name: 'Lucas');

      when(
        () => expenseService.createExpense(
          date: any(named: 'date'),
          category: any(named: 'category'),
          amountInCents: any(named: 'amountInCents'),
          description: any(named: 'description'),
          beneficiario: any(named: 'beneficiario'),
          cnpj: any(named: 'cnpj'),
          dependentId: any(named: 'dependentId'),
          origem: any(named: 'origem'),
          imagePath: any(named: 'imagePath'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildApp(
          expenseService: expenseService,
          recurringService: recurringService,
          recurringDao: recurringDao,
          activeDependents: [dep],
          allDependentsMap: {dep.id: dep},
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('amountField')), '250,00');
      await tester.tap(find.text('Educação'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lucas (Filho(a))').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      verify(
        () => expenseService.createExpense(
          date: any(named: 'date'),
          category: DeductionCategory.educacao,
          amountInCents: 25000,
          description: '',
          dependentId: 'dep-1',
        ),
      ).called(1);
    });

    testWidgets(
      'creates recurring template and first occurrence with selected '
      'dependentId when recurrence toggle is enabled',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final expenseService = _MockExpenseService();
        final recurringService = _MockRecurringExpenseService();
        final recurringDao = _MockRecurringExpenseDao();
        final dep = makeDependent(id: 'dep-1', name: 'Sofia');

        final savedTemplate = RecurringExpense(
          id: 'rec-new',
          description: 'Mensalidade Colégio',
          amountInCents: 80000,
          category: 'educacao',
          frequency: 'MENSAL',
          dayOfMonth: 10,
          referenceDate: DateTime(2025, 5, 10),
          nextDueDate: DateTime(2025, 5, 10),
          dependentId: 'dep-1',
          isActive: true,
          createdAt: DateTime(2025, 5, 10),
        );

        when(
          () => recurringService.createTemplate(
            description: any(named: 'description'),
            amountInCents: any(named: 'amountInCents'),
            category: any(named: 'category'),
            frequency: any(named: 'frequency'),
            referenceDate: any(named: 'referenceDate'),
            dayOfMonth: any(named: 'dayOfMonth'),
            beneficiario: any(named: 'beneficiario'),
            cnpj: any(named: 'cnpj'),
            dependentId: any(named: 'dependentId'),
          ),
        ).thenAnswer((_) async => 'rec-new');

        when(
          () => recurringDao.getById('rec-new'),
        ).thenAnswer((_) async => savedTemplate);

        when(
          () => recurringService.registerOccurrence(
            any(),
            forDate: any(named: 'forDate'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildApp(
            expenseService: expenseService,
            recurringService: recurringService,
            recurringDao: recurringDao,
            activeDependents: [dep],
            allDependentsMap: {dep.id: dep},
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('amountField')), '800,00');
        await tester.tap(find.text('Educação'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownButtonFormField<String?>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sofia (Filho(a))').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Descrição (opcional)'),
          'Mensalidade Colégio',
        );

        await tester.tap(find.text('Gasto recorrente'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        verify(
          () => recurringService.createTemplate(
            description: 'Mensalidade Colégio',
            amountInCents: 80000,
            category: DeductionCategory.educacao,
            frequency: RecurrenceFrequency.mensal,
            referenceDate: any(named: 'referenceDate'),
            dayOfMonth: any(named: 'dayOfMonth'),
            dependentId: 'dep-1',
          ),
        ).called(1);
        verify(
          () => recurringService.registerOccurrence(
            savedTemplate,
            forDate: any(named: 'forDate'),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'editing expense linked to soft-deleted dependent displays removed label '
      'and preserves link when saved unchanged or clears to Titular',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final expenseService = _MockExpenseService();
        final recurringService = _MockRecurringExpenseService();
        final recurringDao = _MockRecurringExpenseDao();
        final deletedDep = makeDependent(
          id: 'dep-old',
          name: 'Pedro',
          deletedAt: DateTime(2025, 6),
        );
        final existing = Expense(
          id: 'exp-1',
          date: DateTime(2025, 3, 10),
          category: 'educacao',
          amountInCents: 100000,
          description: 'Escola Pedro',
          dependentId: 'dep-old',
          origem: 'MANUAL',
          createdAt: DateTime(2025, 3, 10),
        );

        when(
          () => expenseService.updateExpense(
            existing: any(named: 'existing'),
            date: any(named: 'date'),
            category: any(named: 'category'),
            amountInCents: any(named: 'amountInCents'),
            description: any(named: 'description'),
            beneficiario: any(named: 'beneficiario'),
            cnpj: any(named: 'cnpj'),
            dependentId: any(named: 'dependentId'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildApp(
            expenseService: expenseService,
            recurringService: recurringService,
            recurringDao: recurringDao,
            activeDependents: const [],
            allDependentsMap: {deletedDep.id: deletedDep},
            expenseId: 'exp-1',
            existingExpense: existing,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pedro (removido)'), findsOneWidget);

        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        verify(
          () => expenseService.updateExpense(
            existing: existing,
            date: existing.date,
            category: DeductionCategory.educacao,
            amountInCents: 100000,
            description: 'Escola Pedro',
            dependentId: 'dep-old',
          ),
        ).called(1);
      },
    );

    testWidgets(
      'editing expense linked to soft-deleted dependent allows reassigning to '
      'Titular',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final expenseService = _MockExpenseService();
        final recurringService = _MockRecurringExpenseService();
        final recurringDao = _MockRecurringExpenseDao();
        final deletedDep = makeDependent(
          id: 'dep-old',
          name: 'Pedro',
          deletedAt: DateTime(2025, 6),
        );
        final existing = Expense(
          id: 'exp-1',
          date: DateTime(2025, 3, 10),
          category: 'educacao',
          amountInCents: 100000,
          description: 'Escola Pedro',
          dependentId: 'dep-old',
          origem: 'MANUAL',
          createdAt: DateTime(2025, 3, 10),
        );

        when(
          () => expenseService.updateExpense(
            existing: any(named: 'existing'),
            date: any(named: 'date'),
            category: any(named: 'category'),
            amountInCents: any(named: 'amountInCents'),
            description: any(named: 'description'),
            beneficiario: any(named: 'beneficiario'),
            cnpj: any(named: 'cnpj'),
            dependentId: any(named: 'dependentId'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildApp(
            expenseService: expenseService,
            recurringService: recurringService,
            recurringDao: recurringDao,
            activeDependents: const [],
            allDependentsMap: {deletedDep.id: deletedDep},
            expenseId: 'exp-1',
            existingExpense: existing,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pedro (removido)'), findsOneWidget);

        await tester.tap(find.byType(DropdownButtonFormField<String?>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Titular').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        verify(
          () => expenseService.updateExpense(
            existing: existing,
            date: existing.date,
            category: DeductionCategory.educacao,
            amountInCents: 100000,
            description: 'Escola Pedro',
          ),
        ).called(1);
      },
    );
  });
}
