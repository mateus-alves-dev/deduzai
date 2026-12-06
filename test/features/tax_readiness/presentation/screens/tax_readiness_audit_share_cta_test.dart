import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_summary_card_sheet.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const year = 2026;

  Widget buildApp(TaxReadinessReport report) {
    final date = DateTime(year, 5, 10);
    final expense = Expense(
      id: 'exp-1',
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 30000,
      description: 'Consulta',
      origem: 'MANUAL',
      createdAt: date,
    );
    final summary = AnnualSummary(
      fiscalYear: year,
      categories: [
        CategorySummary(
          category: DeductionCategory.saude,
          totalInCents: 30000,
          deductibleInCents: 30000,
          count: 1,
          expenses: [expense],
        ),
      ],
      totalInCents: 30000,
      totalDeductibleInCents: 30000,
    );

    return ProviderScope(
      overrides: [
        taxReadinessAuditProvider(year).overrideWith(
          (_) => Stream.value(report),
        ),
        dueRecurringExpensesProvider.overrideWith((_) => Stream.value([])),
        annualSummaryProvider(year).overrideWith((_) => Stream.value(summary)),
        grossAnnualIncomeProvider(year).overrideWith((_) async => null),
      ],
      child: const MaterialApp(
        home: TaxReadinessAuditScreen(fiscalYear: year),
      ),
    );
  }

  group('TaxReadinessAuditScreen share CTA', () {
    testWidgets(
      'shows "Compartilhar conquista" when evaluated >= 1 and score >= 80 '
      'and opens ShareSummaryCardSheet',
      (tester) async {
        const report = TaxReadinessReport(
          fiscalYear: year,
          score: 80,
          evaluatedExpenseCount: 2,
          isEmpty: false,
        );

        await tester.pumpWidget(buildApp(report));
        await tester.pumpAndSettle();

        final cta = find.text('Compartilhar conquista');
        expect(cta, findsOneWidget);

        await tester.tap(cta);
        await tester.pumpAndSettle();

        expect(find.byType(ShareSummaryCardSheet), findsOneWidget);
        expect(find.text('Compartilhar resumo do IR'), findsOneWidget);
      },
    );

    testWidgets('hides CTA when readiness score is below 80', (tester) async {
      const report = TaxReadinessReport(
        fiscalYear: year,
        score: 79,
        evaluatedExpenseCount: 4,
        isEmpty: false,
      );

      await tester.pumpWidget(buildApp(report));
      await tester.pumpAndSettle();

      expect(find.text('Compartilhar conquista'), findsNothing);
    });

    testWidgets('hides CTA when evaluatedExpenseCount is 0', (tester) async {
      const report = TaxReadinessReport(
        fiscalYear: year,
        score: 100,
        evaluatedExpenseCount: 0,
        isEmpty: true,
      );

      await tester.pumpWidget(buildApp(report));
      await tester.pumpAndSettle();

      expect(find.text('Compartilhar conquista'), findsNothing);
    });
  });
}
