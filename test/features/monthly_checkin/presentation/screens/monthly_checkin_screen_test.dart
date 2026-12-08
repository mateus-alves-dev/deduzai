import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/screens/monthly_checkin_screen.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockMonthlyCheckinDao extends Mock implements MonthlyCheckinDao {}

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late _MockMonthlyCheckinDao mockCheckinDao;
  late _MockNotificationScheduler mockScheduler;

  setUp(() {
    mockCheckinDao = _MockMonthlyCheckinDao();
    mockScheduler = _MockNotificationScheduler();
    when(
      () => mockCheckinDao.upsertCheckin(
        year: any(named: 'year'),
        month: any(named: 'month'),
        outcome: any(named: 'outcome'),
        now: any(named: 'now'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockCheckinDao.deleteByMonth(any(), any()))
        .thenAnswer((_) async => 1);
    when(() => mockScheduler.scheduleAll()).thenAnswer((_) async {});
  });

  Expense makeExpense(String id, DateTime date, {int amount = 25000}) {
    return Expense(
      id: id,
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: amount,
      description: 'Consulta $id',
      cnpj: '11222333000181',
      beneficiario: 'Clínica Vida',
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  RecurringExpense makeRecurring(String id) {
    final refDate = DateTime(2026, 1, 10);
    return RecurringExpense(
      id: id,
      description: 'Plano de Saúde',
      amountInCents: 60000,
      category: DeductionCategory.saude.name,
      frequency: RecurrenceFrequency.mensal.value,
      dayOfMonth: 10,
      referenceDate: refDate,
      nextDueDate: DateTime(2026, 11, 10),
      isActive: true,
      createdAt: refDate,
    );
  }

  AnnualCheckinOverview buildOverviewFor(MonthCheckinReport report) {
    final months = List<MonthCheckinReport>.generate(12, (index) {
      final m = index + 1;
      if (m == report.month) return report;
      return MonthCheckinReport(
        year: report.year,
        month: m,
        status: m == 1 ? MonthCheckinStatus.upToDate : MonthCheckinStatus.open,
        expenseCount: 0,
        totalAmountInCents: 0,
        withReceiptCount: 0,
      );
    });
    return AnnualCheckinOverview(
      fiscalYear: report.year,
      months: months,
      upToDateCount: months.where((m) => m.status.isUpToDate).length,
      eligibleMonthCount: 12,
    );
  }

  Widget buildApp({
    required MonthCheckinReport report,
    List<String>? pushedRoutes,
    List<RecurringExpense> dueRecurrences = const [],
  }) {
    final overview = buildOverviewFor(report);
    final router = GoRouter(
      initialLocation: '/checkin?year=${report.year}&month=${report.month}',
      routes: [
        GoRoute(
          path: '/checkin',
          builder: (_, _) => MonthlyCheckinScreen(
            year: report.year,
            month: report.month,
          ),
        ),
        GoRoute(
          path: '/expenses/new',
          builder: (_, state) {
            pushedRoutes?.add(state.uri.toString());
            return Scaffold(
              appBar: AppBar(),
              body: const Text('New Expense'),
            );
          },
        ),
        GoRoute(
          path: '/expenses/:id',
          builder: (_, state) {
            pushedRoutes?.add(state.uri.toString());
            return Scaffold(
              appBar: AppBar(),
              body: const Text('Edit Expense'),
            );
          },
          routes: [
            GoRoute(
              path: 'receipt',
              builder: (_, state) {
                pushedRoutes?.add(state.uri.toString());
                return Scaffold(
                  appBar: AppBar(),
                  body: const Text('Receipt Viewer'),
                );
              },
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        monthlyCheckinDaoProvider.overrideWithValue(mockCheckinDao),
        notificationSchedulerProvider.overrideWithValue(mockScheduler),
        monthlyCheckinClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 6),
        ),
        annualCheckinOverviewProvider(report.year)
            .overrideWith((_) => Stream.value(overview)),
        dueRecurringExpensesProvider
            .overrideWith((_) => Stream.value(dueRecurrences)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }

  group('MonthlyCheckinScreen', () {
    testWidgets('clean month with expenses closes via "Fechar mês"',
        (tester) async {
      const report = MonthCheckinReport(
        year: 2026,
        month: 11,
        status: MonthCheckinStatus.open,
        expenseCount: 2,
        totalAmountInCents: 50000,
        withReceiptCount: 2,
      );

      await tester.pumpWidget(buildApp(report: report));
      await tester.pumpAndSettle();

      expect(find.text('Novembro/2026'), findsOneWidget);
      expect(find.text('1/12 meses em dia em 2026'), findsOneWidget);
      expect(find.text('Fechar mês'), findsOneWidget);
      expect(
        find.text('Não tive gastos dedutíveis neste mês'),
        findsNothing,
      );

      await tester.ensureVisible(find.text('Fechar mês'));
      await tester.tap(find.text('Fechar mês'));
      await tester.pumpAndSettle();

      verify(
        () => mockCheckinDao.upsertCheckin(
          year: 2026,
          month: 11,
          outcome: 'completed',
          now: DateTime(2026, 12, 6),
        ),
      ).called(1);
    });

    testWidgets(
      'quiet month offers "Não tive gastos dedutíveis neste mês" and persists '
      'no_expenses',
      (tester) async {
        const report = MonthCheckinReport(
          year: 2026,
          month: 10,
          status: MonthCheckinStatus.open,
          expenseCount: 0,
          totalAmountInCents: 0,
          withReceiptCount: 0,
        );

        await tester.pumpWidget(buildApp(report: report));
        await tester.pumpAndSettle();

        final zeroGuiltBtn = find.text(
          'Não tive gastos dedutíveis neste mês',
        );
        expect(zeroGuiltBtn, findsOneWidget);

        await tester.ensureVisible(zeroGuiltBtn);
        await tester.tap(zeroGuiltBtn);
        await tester.pumpAndSettle();

        verify(
          () => mockCheckinDao.upsertCheckin(
            year: 2026,
            month: 10,
            outcome: 'no_expenses',
            now: DateTime(2026, 12, 6),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'pending issues show one-tap links and "Fechar mês mesmo assim"',
      (tester) async {
        final pushed = <String>[];
        final expMissing = makeExpense('exp-1', DateTime(2026, 11, 5));
        final expProvider = makeExpense('exp-2', DateTime(2026, 11, 8));
        final rec = makeRecurring('rec-1');

        final report = MonthCheckinReport(
          year: 2026,
          month: 11,
          status: MonthCheckinStatus.needsReview,
          expenseCount: 2,
          totalAmountInCents: 50000,
          withReceiptCount: 1,
          pendingRecurring: [
            PendingRecurringIssue(
              template: rec,
              dueDates: [DateTime(2026, 11, 10)],
            ),
          ],
          missingReceipts: [
            MissingReceiptIssue(
              expense: expMissing,
              reason: MissingReceiptReason.noReceiptAttached,
            ),
          ],
          missingProviderInfo: [
            MissingProviderInfoIssue(
              expense: expProvider,
              missingCnpj: true,
              missingBeneficiario: false,
            ),
          ],
          duplicateGroups: [
            DuplicateExpenseGroup(
              date: DateTime(2026, 11, 8),
              amountInCents: 25000,
              category: DeductionCategory.saude,
              expenses: [expProvider, expMissing],
            ),
          ],
        );

        await tester.pumpWidget(
          buildApp(
            report: report,
            pushedRoutes: pushed,
            dueRecurrences: [rec],
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Fechar mês mesmo assim'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Fechar mês mesmo assim'), findsOneWidget);
        expect(find.text('Anexar'), findsOneWidget);
        expect(find.text('Completar'), findsOneWidget);
        expect(find.text('Revisar'), findsOneWidget);

        // Tap "Anexar" -> pushes receipt attachment view
        await tester.scrollUntilVisible(
          find.text('Anexar'),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Anexar'));
        await tester.pumpAndSettle();
        expect(pushed, contains('/expenses/exp-1/receipt'));

        // Pop back to check-in screen
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Tap "Completar" -> pushes expense edit form
        await tester.scrollUntilVisible(
          find.text('Completar'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Completar'));
        await tester.pumpAndSettle();
        expect(pushed, contains('/expenses/exp-2'));

        await tester.pageBack();
        await tester.pumpAndSettle();

        // Close despite issues
        await tester.scrollUntilVisible(
          find.text('Fechar mês mesmo assim'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Fechar mês mesmo assim'));
        await tester.pumpAndSettle();

        verify(
          () => mockCheckinDao.upsertCheckin(
            year: 2026,
            month: 11,
            outcome: 'completed',
            now: DateTime(2026, 12, 6),
          ),
        ).called(1);
      },
    );

    testWidgets('closed month allows reopening via "Reabrir mês"',
        (tester) async {
      final report = MonthCheckinReport(
        year: 2026,
        month: 11,
        status: MonthCheckinStatus.upToDate,
        outcome: MonthlyCheckinOutcome.completed,
        completedAt: DateTime(2026, 11, 30),
        expenseCount: 1,
        totalAmountInCents: 25000,
        withReceiptCount: 1,
      );

      await tester.pumpWidget(buildApp(report: report));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Reabrir mês'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Reabrir mês'), findsOneWidget);
      await tester.ensureVisible(find.text('Reabrir mês'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reabrir mês'));
      await tester.pumpAndSettle();

      verify(() => mockCheckinDao.deleteByMonth(2026, 11)).called(1);
    });

    testWidgets('future month disables close actions', (tester) async {
      const report = MonthCheckinReport(
        year: 2026,
        month: 12,
        status: MonthCheckinStatus.future,
        expenseCount: 0,
        totalAmountInCents: 0,
        withReceiptCount: 0,
      );

      await tester.pumpWidget(buildApp(report: report));
      await tester.pumpAndSettle();

      expect(find.text('Fechar mês'), findsNothing);
      expect(
        find.text('Não tive gastos dedutíveis neste mês'),
        findsNothing,
      );
      expect(find.textContaining('ainda não começou'), findsOneWidget);
    });
  });
}
