import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/monthly_checkin_home_card.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Widget buildApp({
    required HomeCheckinState state,
    required List<String> navigatedRoutes,
  }) {
    final router = GoRouter(
      initialLocation: '/expenses',
      routes: [
        GoRoute(
          path: '/expenses',
          builder: (_, _) => const Scaffold(
            body: MonthlyCheckinHomeCard(),
          ),
        ),
        GoRoute(
          path: '/checkin',
          builder: (_, s) {
            navigatedRoutes.add(s.uri.toString());
            return const Scaffold(body: Text('Checkin Target'));
          },
        ),
        GoRoute(
          path: '/summary',
          builder: (_, s) {
            navigatedRoutes.add(s.uri.toString());
            return const Scaffold(body: Text('Summary Target'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        homeCheckinStateProvider.overrideWithValue(AsyncData(state)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }

  group('MonthlyCheckinHomeCard', () {
    testWidgets('shows prior unclosed month CTA and pushes /checkin on tap',
        (tester) async {
      final routes = <String>[];
      const prior = MonthCheckinReport(
        year: 2026,
        month: 11,
        status: MonthCheckinStatus.open,
        expenseCount: 2,
        totalAmountInCents: 40000,
        withReceiptCount: 2,
      );

      await tester.pumpWidget(
        buildApp(
          state: (
            fiscalYear: 2026,
            upToDateCount: 2,
            eligibleMonthCount: 12,
            actionableMonth: prior,
          ),
          navigatedRoutes: routes,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fechar Novembro/2026'), findsOneWidget);
      expect(find.text('2 gastos · 2/12 meses em dia'), findsOneWidget);

      await tester.tap(find.text('Fechar Novembro/2026'));
      await tester.pumpAndSettle();

      expect(routes, ['/checkin?year=2026&month=11']);
    });

    testWidgets('shows issue count for actionable month with compliance issues',
        (tester) async {
      final routes = <String>[];
      final exp = Expense(
        id: 'e1',
        date: DateTime(2026, 12, 4),
        category: DeductionCategory.saude.name,
        amountInCents: 15000,
        description: 'Consulta',
        origem: 'MANUAL',
        createdAt: DateTime(2026, 12, 4),
      );
      final current = MonthCheckinReport(
        year: 2026,
        month: 12,
        status: MonthCheckinStatus.needsReview,
        expenseCount: 1,
        totalAmountInCents: 15000,
        withReceiptCount: 0,
        missingReceipts: [
          MissingReceiptIssue(
            expense: exp,
            reason: MissingReceiptReason.noReceiptAttached,
          ),
        ],
      );

      await tester.pumpWidget(
        buildApp(
          state: (
            fiscalYear: 2026,
            upToDateCount: 5,
            eligibleMonthCount: 12,
            actionableMonth: current,
          ),
          navigatedRoutes: routes,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Revisar Dezembro/2026'), findsOneWidget);
      expect(find.text('1 pendência · 5/12 meses em dia'), findsOneWidget);

      await tester.tap(find.text('Revisar Dezembro/2026'));
      await tester.pumpAndSettle();

      expect(routes, ['/checkin?year=2026&month=12']);
    });

    testWidgets('calm state shows compact progress pill and navigates to /summary',
        (tester) async {
      final routes = <String>[];

      await tester.pumpWidget(
        buildApp(
          state: (
            fiscalYear: 2026,
            upToDateCount: 3,
            eligibleMonthCount: 12,
            actionableMonth: null,
          ),
          navigatedRoutes: routes,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3/12 meses em dia'), findsOneWidget);
      expect(find.text('Ver calendário'), findsOneWidget);

      await tester.tap(find.text('Ver calendário'));
      await tester.pumpAndSettle();

      expect(routes, ['/summary']);
    });
  });
}
