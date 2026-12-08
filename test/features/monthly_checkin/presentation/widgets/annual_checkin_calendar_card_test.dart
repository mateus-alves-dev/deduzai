import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/annual_checkin_calendar_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  AnnualCheckinOverview buildSampleOverview() {
    final statuses = [
      MonthCheckinStatus.upToDate,
      MonthCheckinStatus.noExpensesConfirmed,
      MonthCheckinStatus.closedWithIssues,
      MonthCheckinStatus.needsReview,
      MonthCheckinStatus.open,
      MonthCheckinStatus.upToDate,
      MonthCheckinStatus.open,
      MonthCheckinStatus.open,
      MonthCheckinStatus.open,
      MonthCheckinStatus.open,
      MonthCheckinStatus.future,
      MonthCheckinStatus.future,
    ];
    final months = List<MonthCheckinReport>.generate(12, (index) {
      return MonthCheckinReport(
        year: 2026,
        month: index + 1,
        status: statuses[index],
        expenseCount: 0,
        totalAmountInCents: 0,
        withReceiptCount: 0,
      );
    });
    return AnnualCheckinOverview(
      fiscalYear: 2026,
      months: months,
      upToDateCount: months.where((m) => m.status.isUpToDate).length,
      eligibleMonthCount: months.where((m) => !m.status.isFuture).length,
    );
  }

  Widget buildApp({
    required AnnualCheckinOverview overview,
    required List<String> navigatedRoutes,
  }) {
    final router = GoRouter(
      initialLocation: '/summary',
      routes: [
        GoRoute(
          path: '/summary',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: AnnualCheckinCalendarCard(fiscalYear: overview.fiscalYear),
            ),
          ),
        ),
        GoRoute(
          path: '/checkin',
          builder: (_, state) {
            navigatedRoutes.add(state.uri.toString());
            return const Scaffold(body: Text('Checkin Detail'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        annualCheckinOverviewProvider(overview.fiscalYear)
            .overrideWith((_) => Stream.value(overview)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }

  group('AnnualCheckinCalendarCard', () {
    testWidgets(
      'renders 12 months with accessible non-color indicators and counter',
      (tester) async {
        final routes = <String>[];
        final overview = buildSampleOverview();

        await tester.pumpWidget(
          buildApp(overview: overview, navigatedRoutes: routes),
        );
        await tester.pumpAndSettle();

        expect(find.text('Calendário de fechamento'), findsOneWidget);
        expect(find.text('3/12 meses em dia'), findsOneWidget);

        for (final label in [
          'Jan',
          'Fev',
          'Mar',
          'Abr',
          'Mai',
          'Jun',
          'Jul',
          'Ago',
          'Set',
          'Out',
          'Nov',
          'Dez',
        ]) {
          expect(find.text(label), findsOneWidget);
        }

        // Verify accessible icons/labels for distinct statuses
        expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
        expect(find.byIcon(Icons.event_available_outlined), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(find.byIcon(Icons.pending_actions_outlined), findsOneWidget);
        expect(find.byIcon(Icons.schedule_outlined), findsNWidgets(2));
      },
    );

    testWidgets('tapping non-future month opens /checkin while future is ignored',
        (tester) async {
      final routes = <String>[];
      final overview = buildSampleOverview();

      await tester.pumpWidget(
        buildApp(overview: overview, navigatedRoutes: routes),
      );
      await tester.pumpAndSettle();

      // Future month (Dez) should not navigate
      await tester.tap(find.text('Dez'));
      await tester.pumpAndSettle();
      expect(routes, isEmpty);

      // Non-future month (Mar) should navigate to /checkin?year=2026&month=3
      await tester.tap(find.text('Mar'));
      await tester.pumpAndSettle();
      expect(routes, ['/checkin?year=2026&month=3']);
    });
  });
}
