import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/search/presentation/providers/search_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  Expense makeExpense({
    required String id,
    required String description,
    DeductionCategory category = DeductionCategory.saude,
    int amountInCents = 20000,
    DateTime? date,
  }) {
    final effective = date ?? DateTime(2025, 6, 15, 10, 30);
    return Expense(
      id: id,
      date: effective,
      category: category.name,
      amountInCents: amountInCents,
      description: description,
      origem: 'MANUAL',
      createdAt: effective,
    );
  }

  RecurringExpense makeRecurring({
    required String id,
    required String description,
  }) {
    final refDate = DateTime(2025, 1, 10);
    return RecurringExpense(
      id: id,
      description: description,
      amountInCents: 65000,
      category: DeductionCategory.saude.name,
      frequency: RecurrenceFrequency.mensal.value,
      dayOfMonth: 10,
      referenceDate: refDate,
      nextDueDate: DateTime(2025, 3, 10),
      isActive: true,
      createdAt: refDate,
    );
  }

  Widget buildHarness({
    required TaxReadinessReport report,
    required List<String> pushedLocations,
    List<RecurringExpense> dueRecurring = const [],
    void Function(ProviderContainer container)? onContainerReady,
  }) {
    final router = GoRouter(
      initialLocation: '/summary/audit',
      routes: [
        GoRoute(
          path: '/summary/audit',
          builder: (_, _) =>
              TaxReadinessAuditScreen(fiscalYear: report.fiscalYear),
        ),
        GoRoute(
          path: '/expenses/:id',
          builder: (_, state) {
            pushedLocations.add(state.uri.toString());
            return Scaffold(
              appBar: AppBar(),
              body: Text('Expense Detail ${state.pathParameters['id']}'),
            );
          },
        ),
        GoRoute(
          path: '/search',
          builder: (_, state) {
            pushedLocations.add(state.uri.toString());
            return Scaffold(
              appBar: AppBar(),
              body: const Text('Search Screen Stub'),
            );
          },
        ),
        GoRoute(
          path: '/recurring',
          builder: (_, state) {
            pushedLocations.add(state.uri.toString());
            return Scaffold(
              appBar: AppBar(),
              body: const Text('Recurring Screen Stub'),
            );
          },
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) {
                pushedLocations.add(state.uri.toString());
                return Scaffold(
                  appBar: AppBar(),
                  body: Text(
                    'Recurring Form ${state.pathParameters['id']}',
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        taxReadinessAuditProvider(report.fiscalYear).overrideWith(
          (ref) => Stream.value(report),
        ),
        dueRecurringExpensesProvider.overrideWith(
          (ref) => Stream.value(dueRecurring),
        ),
      ],
      child: Builder(
        builder: (context) {
          onContainerReady?.call(ProviderScope.containerOf(context));
          return MaterialApp.router(routerConfig: router);
        },
      ),
    );
  }

  group('TaxReadinessAuditScreen', () {
    testWidgets('shows passing checkmarks for all four sections when ready', (
      tester,
    ) async {
      const report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 100,
        evaluatedExpenseCount: 3,
        isEmpty: false,
      );

      await tester.pumpWidget(
        buildHarness(report: report, pushedLocations: []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pronto para o IR?'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Tudo pronto para o IR'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
      expect(find.text('OK'), findsNWidgets(4));
      expect(find.text('Comprovantes'), findsOneWidget);
      expect(
        find.text('Dados do prestador (Saúde e Educação)'),
        findsOneWidget,
      );
      expect(find.text('Gastos recorrentes pendentes'), findsOneWidget);
      expect(find.text('Possíveis duplicidades'), findsOneWidget);
    });

    testWidgets(
      'deep links flagged expenses to /expenses/:id across all expense '
      'sections',
      (tester) async {
        final missingReceiptExp = makeExpense(
          id: 'exp-missing-rec',
          description: 'Exame de sangue',
        );
        final missingProviderExp = makeExpense(
          id: 'exp-missing-prov',
          description: 'Mensalidade escolar',
          category: DeductionCategory.educacao,
        );
        final dup1 = makeExpense(
          id: 'exp-dup-1',
          description: 'Consulta duplicada A',
          date: DateTime(2025, 8, 5, 9),
        );
        final dup2 = makeExpense(
          id: 'exp-dup-2',
          description: 'Consulta duplicada B',
          date: DateTime(2025, 8, 5, 14),
        );

        final report = TaxReadinessReport(
          fiscalYear: 2025,
          score: 45,
          evaluatedExpenseCount: 4,
          isEmpty: false,
          missingReceipts: [
            MissingReceiptIssue(
              expense: missingReceiptExp,
              reason: MissingReceiptReason.noReceiptAttached,
            ),
          ],
          missingProviderInfo: [
            MissingProviderInfoIssue(
              expense: missingProviderExp,
              missingCnpj: true,
              missingBeneficiario: false,
            ),
          ],
          duplicateGroups: [
            DuplicateExpenseGroup(
              date: DateTime(2025, 8, 5),
              amountInCents: 20000,
              category: DeductionCategory.saude,
              expenses: [dup2, dup1],
            ),
          ],
        );

        final pushed = <String>[];
        await tester.pumpWidget(
          buildHarness(report: report, pushedLocations: pushed),
        );
        await tester.pumpAndSettle();

        // 1. Tap missing receipt expense -> /expenses/exp-missing-rec
        await tester.tap(find.text('Exame de sangue'));
        await tester.pumpAndSettle();
        expect(pushed.last, '/expenses/exp-missing-rec');
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. Tap missing provider expense -> /expenses/exp-missing-prov
        await tester.scrollUntilVisible(
          find.text('Mensalidade escolar'),
          200,
        );
        await tester.tap(find.text('Mensalidade escolar'));
        await tester.pumpAndSettle();
        expect(pushed.last, '/expenses/exp-missing-prov');
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3. Tap duplicate expense -> /expenses/exp-dup-2
        await tester.scrollUntilVisible(
          find.text('Consulta duplicada B'),
          200,
        );
        await tester.tap(find.text('Consulta duplicada B'));
        await tester.pumpAndSettle();
        expect(pushed.last, '/expenses/exp-dup-2');
      },
    );

    testWidgets(
      'tapping "Ver na busca" applies fiscal-year withoutReceipt preset and '
      'pushes /search',
      (tester) async {
        final exp = makeExpense(
          id: 'exp-1',
          description: 'Dentista sem recibo',
        );
        final report = TaxReadinessReport(
          fiscalYear: 2025,
          score: 75,
          evaluatedExpenseCount: 2,
          isEmpty: false,
          missingReceipts: [
            MissingReceiptIssue(
              expense: exp,
              reason: MissingReceiptReason.fileMissingOnDisk,
            ),
          ],
        );

        final pushed = <String>[];
        late ProviderContainer container;
        await tester.pumpWidget(
          buildHarness(
            report: report,
            pushedLocations: pushed,
            onContainerReady: (c) => container = c,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Arquivo não encontrado no dispositivo'),
          findsOneWidget,
        );

        await tester.tap(find.text('Ver na busca'));
        await tester.pumpAndSettle();

        expect(pushed, ['/search']);
        final filter = container.read(searchNotifierProvider);
        expect(filter.dateFrom, DateTime(2025));
        expect(filter.dateTo, DateTime(2025, 12, 31, 23, 59, 59));
        expect(filter.receiptFilter, SearchReceiptFilter.withoutReceipt);
      },
    );

    testWidgets(
      'supports pending recurring deep links (/recurring/:id and registration '
      'sheet)',
      (tester) async {
        final template = makeRecurring(
          id: 'rec-plan',
          description: 'Plano Unimed',
        );
        final report = TaxReadinessReport(
          fiscalYear: 2025,
          score: 50,
          evaluatedExpenseCount: 1,
          isEmpty: false,
          pendingRecurring: [
            PendingRecurringIssue(
              template: template,
              dueDates: [DateTime(2025, 3, 10), DateTime(2025, 4, 10)],
            ),
          ],
        );

        final pushed = <String>[];
        await tester.pumpWidget(
          buildHarness(
            report: report,
            pushedLocations: pushed,
            dueRecurring: [template],
          ),
        );
        await tester.pumpAndSettle();

        // 1. Tap individual template -> /recurring/rec-plan
        await tester.scrollUntilVisible(find.text('Plano Unimed'), 200);
        await tester.tap(find.text('Plano Unimed'));
        await tester.pumpAndSettle();
        expect(pushed.last, '/recurring/rec-plan');
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. Tap "Gerenciar recorrências" -> /recurring
        await tester.tap(find.text('Gerenciar recorrências'));
        await tester.pumpAndSettle();
        expect(pushed.last, '/recurring');
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3. Tap "Registrar pendentes" -> opens registration bottom sheet
        await tester.tap(find.text('Registrar pendentes'));
        await tester.pumpAndSettle();
        expect(find.text('Registrar recorrências'), findsOneWidget);
      },
    );
  });
}
