import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/screens/annual_summary_screen.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart';
import 'package:deduzai/features/tax_readiness/presentation/widgets/tax_readiness_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppSettingsDao extends Mock implements AppSettingsDao {}

void main() {
  late _MockAppSettingsDao mockSettingsDao;
  final currentYear = DateTime.now().year;
  final previousYear = currentYear - 1;

  setUp(() {
    mockSettingsDao = _MockAppSettingsDao();
    when(() => mockSettingsDao.setValue(any(), any())).thenAnswer((_) async {});
    when(() => mockSettingsDao.getValue(any())).thenAnswer((_) async => null);
  });

  Expense makeExpense(String id, int year) {
    final date = DateTime(year, 5, 10);
    return Expense(
      id: id,
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 25000,
      description: 'Consulta $year',
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  RecurringExpense makeRecurring(String id, int year) {
    final refDate = DateTime(year, 1, 10);
    return RecurringExpense(
      id: id,
      description: 'Plano de Saúde',
      amountInCents: 75000,
      category: DeductionCategory.saude.name,
      frequency: RecurrenceFrequency.mensal.value,
      dayOfMonth: 10,
      referenceDate: refDate,
      nextDueDate: DateTime(year, 2, 10),
      isActive: true,
      createdAt: refDate,
    );
  }

  AnnualSummary makeSummary(int year, {bool empty = false}) {
    if (empty) {
      return AnnualSummary(
        fiscalYear: year,
        categories: const [],
        totalInCents: 0,
        totalDeductibleInCents: 0,
      );
    }
    final exp = makeExpense('exp-$year', year);
    return AnnualSummary(
      fiscalYear: year,
      categories: [
        CategorySummary(
          category: DeductionCategory.saude,
          totalInCents: exp.amountInCents,
          deductibleInCents: exp.amountInCents,
          count: 1,
          expenses: [exp],
        ),
      ],
      totalInCents: exp.amountInCents,
      totalDeductibleInCents: exp.amountInCents,
    );
  }

  Widget buildApp({
    required Map<int, AnnualSummary> summaries,
    required Map<int, TaxReadinessReport> reports,
  }) {
    final router = GoRouter(
      initialLocation: '/summary',
      routes: [
        GoRoute(
          path: '/summary',
          builder: (_, _) => const AnnualSummaryScreen(),
          routes: [
            GoRoute(
              path: 'audit',
              builder: (_, state) {
                final yearParam = state.uri.queryParameters['year'];
                final year = yearParam != null
                    ? int.tryParse(yearParam)
                    : null;
                return TaxReadinessAuditScreen(fiscalYear: year);
              },
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        appSettingsDaoProvider.overrideWithValue(mockSettingsDao),
        dependentListProvider.overrideWith((ref) => Stream.value(const [])),
        dueRecurringExpensesProvider.overrideWith(
          (ref) => Stream.value(const []),
        ),
        for (final entry in summaries.entries) ...[
          annualSummaryProvider(entry.key).overrideWith(
            (ref) => Stream.value(entry.value),
          ),
          grossAnnualIncomeProvider(entry.key).overrideWith(
            (ref) async => null,
          ),
        ],
        for (final entry in reports.entries) ...[
          taxReadinessAuditProvider(entry.key).overrideWith(
            (ref) => Stream.value(entry.value),
          ),
          annualCheckinOverviewProvider(entry.key).overrideWith(
            (ref) => Stream.value(
              AnnualCheckinOverview(
                fiscalYear: entry.key,
                months: const [],
                upToDateCount: 0,
                eligibleMonthCount: 0,
              ),
            ),
          ),
        ],
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  group('AnnualSummaryScreen TaxReadinessCard integration', () {
    testWidgets(
      'updates TaxReadinessCard reactively on year switch and opens '
      '/summary/audit on tap',
      (tester) async {
        final currentExp = makeExpense('exp-curr', currentYear);
        final currentReport = TaxReadinessReport(
          fiscalYear: currentYear,
          score: 50,
          evaluatedExpenseCount: 1,
          isEmpty: false,
          missingReceipts: [
            MissingReceiptIssue(
              expense: currentExp,
              reason: MissingReceiptReason.noReceiptAttached,
            ),
          ],
        );
        final prevReport = TaxReadinessReport(
          fiscalYear: previousYear,
          score: 100,
          evaluatedExpenseCount: 1,
          isEmpty: false,
        );

        await tester.pumpWidget(
          buildApp(
            summaries: {
              currentYear: makeSummary(currentYear),
              previousYear: makeSummary(previousYear),
            },
            reports: {
              currentYear: currentReport,
              previousYear: prevReport,
            },
          ),
        );
        await tester.pumpAndSettle();

        // Current year shows 50% and active issue.
        expect(find.byType(TaxReadinessCard), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('Atenção necessária'), findsOneWidget);
        expect(find.text('1 sem comprovante'), findsOneWidget);

        // Switch to previous year via YearSelector button.
        await tester.tap(find.byTooltip('Ano anterior'));
        await tester.pumpAndSettle();

        expect(find.text('$previousYear'), findsOneWidget);
        expect(find.text('100%'), findsOneWidget);
        expect(find.text('Tudo pronto para o IR'), findsOneWidget);

        // Tap TaxReadinessCard -> navigates to /summary/audit?year=previousYear
        await tester.tap(find.text('Pronto para o IR?'));
        await tester.pumpAndSettle();

        expect(find.byType(TaxReadinessAuditScreen), findsOneWidget);
        expect(find.text('Ano-calendário $previousYear'), findsOneWidget);
      },
    );

    testWidgets(
      'surfaces TaxReadinessCard above _EmptyState when empty year has '
      'pending recurring expenses',
      (tester) async {
        final template = makeRecurring('rec-1', currentYear);
        final reportWithPending = TaxReadinessReport(
          fiscalYear: currentYear,
          score: 0,
          evaluatedExpenseCount: 0,
          isEmpty: false,
          pendingRecurring: [
            PendingRecurringIssue(
              template: template,
              dueDates: [DateTime(currentYear, 2, 10)],
            ),
          ],
        );

        await tester.pumpWidget(
          buildApp(
            summaries: {
              currentYear: makeSummary(currentYear, empty: true),
            },
            reports: {
              currentYear: reportWithPending,
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TaxReadinessCard), findsOneWidget);
        expect(find.text('1 recorrência pendente'), findsOneWidget);
        expect(
          find.text('Nenhum gasto registrado em $currentYear.'),
          findsOneWidget,
        );

        // Verify TaxReadinessCard is positioned above the empty-state message.
        final cardTop = tester.getTopLeft(find.byType(TaxReadinessCard)).dy;
        final emptyTextTop = tester
            .getTopLeft(find.text('Nenhum gasto registrado em $currentYear.'))
            .dy;
        expect(cardTop, lessThan(emptyTextTop));
      },
    );

    testWidgets(
      'hides TaxReadinessCard when empty year has no pending recurring '
      'expenses',
      (tester) async {
        final emptyReport = TaxReadinessReport(
          fiscalYear: currentYear,
          score: 100,
          evaluatedExpenseCount: 0,
          isEmpty: true,
        );

        await tester.pumpWidget(
          buildApp(
            summaries: {
              currentYear: makeSummary(currentYear, empty: true),
            },
            reports: {
              currentYear: emptyReport,
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pronto para o IR?'), findsNothing);
        expect(
          find.text('Nenhum gasto registrado em $currentYear.'),
          findsOneWidget,
        );
      },
    );
  });
}
