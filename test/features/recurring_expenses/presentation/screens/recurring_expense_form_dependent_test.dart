import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/recurring_expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/recurring_expenses/domain/recurring_expense_service.dart';
import 'package:deduzai/features/recurring_expenses/presentation/screens/recurring_expense_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRecurringExpenseService extends Mock
    implements RecurringExpenseService {}

class _MockRecurringExpenseDao extends Mock implements RecurringExpenseDao {}

void main() {
  setUpAll(() {
    registerFallbackValue(DeductionCategory.saude);
    registerFallbackValue(RecurrenceFrequency.mensal);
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
  }) => Dependent(
    id: id,
    name: name,
    relationship: 'FILHO',
    birthDate: DateTime(2016, 4, 10),
    createdAt: DateTime(2025),
  );

  Widget buildApp({
    required _MockRecurringExpenseService service,
    required _MockRecurringExpenseDao dao,
    required List<Dependent> activeDependents,
    required Map<String, Dependent> allDependentsMap,
    String? recurringId,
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
              builder: (_, _) =>
                  RecurringExpenseFormScreen(recurringId: recurringId),
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        recurringExpenseServiceProvider.overrideWithValue(service),
        recurringExpenseDaoProvider.overrideWithValue(dao),
        dependentListProvider.overrideWith(
          (_) => Stream.value(activeDependents),
        ),
        allDependentsMapProvider.overrideWith(
          (_) => Stream.value(allDependentsMap),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  group('RecurringExpenseFormScreen dependent linking', () {
    testWidgets('creates recurring template linked to selected dependent', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _MockRecurringExpenseService();
      final dao = _MockRecurringExpenseDao();
      final dep = makeDependent(id: 'dep-1', name: 'Ana');

      when(
        () => service.createTemplate(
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
      ).thenAnswer((_) async => 'rec-1');

      await tester.pumpWidget(
        buildApp(
          service: service,
          dao: dao,
          activeDependents: [dep],
          allDependentsMap: {dep.id: dep},
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '950,00');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Descrição'),
        'Escola Ana',
      );
      await tester.tap(find.text('Educação'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana (Filho(a))').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      verify(
        () => service.createTemplate(
          description: 'Escola Ana',
          amountInCents: 95000,
          category: DeductionCategory.educacao,
          frequency: RecurrenceFrequency.mensal,
          referenceDate: any(named: 'referenceDate'),
          dayOfMonth: any(named: 'dayOfMonth'),
          dependentId: 'dep-1',
        ),
      ).called(1);
    });

    testWidgets('edits existing recurring template dependent attribution', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = _MockRecurringExpenseService();
      final dao = _MockRecurringExpenseDao();
      final dep1 = makeDependent(id: 'dep-1', name: 'Ana');
      final dep2 = makeDependent(id: 'dep-2', name: 'Bruno');
      final existing = RecurringExpense(
        id: 'rec-1',
        description: 'Plano de Saúde',
        amountInCents: 60000,
        category: 'saude',
        frequency: 'MENSAL',
        dayOfMonth: 10,
        referenceDate: DateTime(2025, 1, 10),
        nextDueDate: DateTime(2025, 2, 10),
        dependentId: 'dep-1',
        isActive: true,
        createdAt: DateTime(2025),
      );

      when(() => dao.getById('rec-1')).thenAnswer((_) async => existing);
      when(
        () => service.updateTemplate(
          existing: any(named: 'existing'),
          description: any(named: 'description'),
          amountInCents: any(named: 'amountInCents'),
          category: any(named: 'category'),
          frequency: any(named: 'frequency'),
          referenceDate: any(named: 'referenceDate'),
          dayOfMonth: any(named: 'dayOfMonth'),
          beneficiario: any(named: 'beneficiario'),
          cnpj: any(named: 'cnpj'),
          dependentId: any(named: 'dependentId'),
          isActive: any(named: 'isActive'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildApp(
          service: service,
          dao: dao,
          activeDependents: [dep1, dep2],
          allDependentsMap: {dep1.id: dep1, dep2.id: dep2},
          recurringId: 'rec-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ana (Filho(a))'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bruno (Filho(a))').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      verify(
        () => service.updateTemplate(
          existing: existing,
          description: 'Plano de Saúde',
          amountInCents: 60000,
          category: DeductionCategory.saude,
          frequency: RecurrenceFrequency.mensal,
          referenceDate: existing.referenceDate,
          dayOfMonth: 10,
          dependentId: 'dep-2',
          isActive: true,
        ),
      ).called(1);
    });
  });
}
