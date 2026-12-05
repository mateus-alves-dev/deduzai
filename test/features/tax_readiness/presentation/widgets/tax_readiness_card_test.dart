import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/widgets/tax_readiness_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Expense makeExpense(String id) {
    final date = DateTime(2025, 6, 15);
    return Expense(
      id: id,
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 15000,
      description: 'Consulta médica',
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  Widget buildHarness({
    required TaxReadinessReport report,
    List<String>? pushedLocations,
  }) {
    final router = GoRouter(
      initialLocation: '/summary',
      routes: [
        GoRoute(
          path: '/summary',
          builder: (_, _) => Scaffold(
            body: TaxReadinessCard(fiscalYear: report.fiscalYear),
          ),
          routes: [
            GoRoute(
              path: 'audit',
              builder: (_, state) {
                pushedLocations?.add(state.uri.toString());
                return const Scaffold(body: Text('Audit Screen Stub'));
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
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  group('TaxReadinessCard', () {
    testWidgets('renders 100% ready state with AppColors.success', (
      tester,
    ) async {
      const report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 100,
        evaluatedExpenseCount: 4,
        isEmpty: false,
      );

      await tester.pumpWidget(buildHarness(report: report));
      await tester.pumpAndSettle();

      expect(find.text('Pronto para o IR?'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Tudo pronto para o IR'), findsOneWidget);
      expect(find.text('0 pendências'), findsOneWidget);
      expect(find.text('Ver checklist'), findsOneWidget);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 1.0);
      expect(indicator.color, AppColors.success);
    });

    testWidgets('renders 70-99% active-issues state with AppColors.warning', (
      tester,
    ) async {
      final report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 80,
        evaluatedExpenseCount: 5,
        isEmpty: false,
        missingReceipts: [
          MissingReceiptIssue(
            expense: makeExpense('e1'),
            reason: MissingReceiptReason.noReceiptAttached,
          ),
        ],
      );

      await tester.pumpWidget(buildHarness(report: report));
      await tester.pumpAndSettle();

      expect(find.text('Pronto para o IR?'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('Quase pronto'), findsOneWidget);
      expect(find.text('1 pendência'), findsOneWidget);
      expect(find.text('1 sem comprovante'), findsOneWidget);
      expect(find.text('Ver pendências'), findsOneWidget);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 0.8);
      expect(indicator.color, AppColors.warning);
    });

    testWidgets('renders <70% active-issues state with AppColors.error', (
      tester,
    ) async {
      final exp = makeExpense('e1');
      final report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 40,
        evaluatedExpenseCount: 2,
        isEmpty: false,
        missingReceipts: [
          MissingReceiptIssue(
            expense: exp,
            reason: MissingReceiptReason.fileMissingOnDisk,
          ),
        ],
        missingProviderInfo: [
          MissingProviderInfoIssue(
            expense: exp,
            missingCnpj: true,
            missingBeneficiario: true,
          ),
        ],
      );

      await tester.pumpWidget(buildHarness(report: report));
      await tester.pumpAndSettle();

      expect(find.text('40%'), findsOneWidget);
      expect(find.text('Atenção necessária'), findsOneWidget);
      expect(find.text('2 pendências'), findsOneWidget);
      expect(find.text('1 sem comprovante'), findsOneWidget);
      expect(find.text('1 sem CNPJ/beneficiário'), findsOneWidget);

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 0.4);
      expect(indicator.color, AppColors.error);
    });

    testWidgets('hides card when report is empty', (tester) async {
      const report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 100,
        evaluatedExpenseCount: 0,
        isEmpty: true,
      );

      await tester.pumpWidget(buildHarness(report: report));
      await tester.pumpAndSettle();

      expect(find.text('Pronto para o IR?'), findsNothing);
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('tapping card navigates to /summary/audit with year query', (
      tester,
    ) async {
      final pushed = <String>[];
      final report = TaxReadinessReport(
        fiscalYear: 2025,
        score: 75,
        evaluatedExpenseCount: 3,
        isEmpty: false,
        missingReceipts: [
          MissingReceiptIssue(
            expense: makeExpense('e1'),
            reason: MissingReceiptReason.noReceiptAttached,
          ),
        ],
      );

      await tester.pumpWidget(
        buildHarness(report: report, pushedLocations: pushed),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pronto para o IR?'));
      await tester.pumpAndSettle();

      expect(pushed, ['/summary/audit?year=2025']);
      expect(find.text('Audit Screen Stub'), findsOneWidget);
    });
  });
}
