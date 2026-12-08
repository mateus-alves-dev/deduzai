import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/dependents_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/screens/annual_summary_screen.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_summary_card_sheet.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:deduzai/features/monthly_summary/presentation/providers/monthly_summary_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsDao extends Mock implements AppSettingsDao {}

class _MockDependentsDao extends Mock implements DependentsDao {}

void main() {
  final now = DateTime.now();
  final year = now.year;
  final period = (year: year, month: now.month);
  final shareButton = find.byWidgetPredicate(
    (widget) =>
        widget is IconButton && widget.tooltip == 'Compartilhar resumo',
  );

  setUpAll(() => initializeDateFormatting('pt_BR'));

  Widget buildApp({required bool empty}) {
    final settings = _MockSettingsDao();
    when(() => settings.setValue(any(), any())).thenAnswer((_) async {});
    final dependents = _MockDependentsDao();
    when(dependents.getAllIncludingDeleted).thenAnswer((_) async => []);

    final date = DateTime(year, 3, 15);
    final expense = Expense(
      id: 'exp-1',
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 40000,
      description: 'Consulta',
      origem: 'MANUAL',
      createdAt: date,
    );

    final summary = empty
        ? AnnualSummary(
            fiscalYear: year,
            categories: const [],
            totalInCents: 0,
            totalDeductibleInCents: 0,
          )
        : AnnualSummary(
            fiscalYear: year,
            categories: [
              CategorySummary(
                category: DeductionCategory.saude,
                totalInCents: 40000,
                deductibleInCents: 40000,
                count: 1,
                expenses: [expense],
              ),
            ],
            totalInCents: 40000,
            totalDeductibleInCents: 40000,
          );

    return ProviderScope(
      overrides: [
        annualSummaryProvider(year).overrideWith((_) => Stream.value(summary)),
        monthlySummaryProvider(period).overrideWith(
          (_) async => MonthlySummary(
            year: year,
            month: period.month,
            categories: const [],
            ytdCategories: const [],
            totalInCents: 0,
            prevMonthTotalInCents: 0,
          ),
        ),
        appSettingsDaoProvider.overrideWithValue(settings),
        dependentsDaoProvider.overrideWithValue(dependents),
        dependentListProvider.overrideWith((_) => Stream.value([])),
        grossAnnualIncomeProvider(year).overrideWith((_) async => null),
        taxReadinessAuditProvider(year).overrideWith(
          (_) => Stream.value(
            TaxReadinessReport(
              fiscalYear: year,
              score: empty ? 0 : 100,
              evaluatedExpenseCount: empty ? 0 : 1,
              isEmpty: empty,
            ),
          ),
        ),
        annualCheckinOverviewProvider(year).overrideWith(
          (_) => Stream.value(
            AnnualCheckinOverview(
              fiscalYear: year,
              months: const [],
              upToDateCount: 0,
              eligibleMonthCount: 0,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const AnnualSummaryScreen(),
      ),
    );
  }

  group('AnnualSummaryScreen share card entry point', () {
    testWidgets('hides share button in empty state', (tester) async {
      await tester.pumpWidget(buildApp(empty: true));
      await tester.pumpAndSettle();

      expect(shareButton, findsNothing);
    });

    testWidgets(
      'shows share button on non-empty Annual tab, hides on Mensal, '
      'and opens ShareSummaryCardSheet',
      (tester) async {
        await tester.pumpWidget(buildApp(empty: false));
        await tester.pumpAndSettle();

        expect(shareButton, findsOneWidget);

        await tester.tap(find.text('Mensal'));
        await tester.pumpAndSettle();
        expect(shareButton, findsNothing);

        await tester.tap(find.text('Anual'));
        await tester.pumpAndSettle();
        expect(shareButton, findsOneWidget);

        await tester.tap(shareButton);
        await tester.pumpAndSettle();

        expect(find.byType(ShareSummaryCardSheet), findsOneWidget);
        expect(find.text('Compartilhar resumo do IR'), findsOneWidget);
      },
    );
  });
}
