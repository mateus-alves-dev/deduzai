import 'package:deduzai/app/app_shell.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/accountant_sync/presentation/screens/my_accountant_screen.dart';
import 'package:deduzai/features/annual_summary/presentation/screens/annual_summary_screen.dart';
import 'package:deduzai/features/backup/presentation/screens/backup_restore_screen.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/camera_capture_screen.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/expense_form_screen.dart';
import 'package:deduzai/features/expense_list/presentation/screens/expense_list_screen.dart';
import 'package:deduzai/features/monthly_checkin/presentation/screens/monthly_checkin_screen.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:deduzai/features/receipt_gallery/presentation/screens/archived_receipts_screen.dart';
import 'package:deduzai/features/receipt_gallery/presentation/screens/receipt_viewer_screen.dart';
import 'package:deduzai/features/recurring_expenses/presentation/screens/recurring_expense_form_screen.dart';
import 'package:deduzai/features/recurring_expenses/presentation/screens/recurring_expenses_screen.dart';
import 'package:deduzai/features/search/presentation/screens/search_screen.dart';
import 'package:deduzai/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:deduzai/features/settings/presentation/screens/terms_of_use_screen.dart';
import 'package:deduzai/features/tax_readiness/presentation/screens/tax_readiness_audit_screen.dart';
import 'package:deduzai/features/tips/presentation/screens/tips_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingCompleted = ref.watch(initialOnboardingCompletedProvider);
  final router = createRouter(
    initialLocation: onboardingCompleted ? '/expenses' : '/onboarding',
  );
  ref.onDispose(router.dispose);
  return router;
});

({int year, int month})? parseCheckinPayload(String payload) {
  final match = RegExp(r'^checkin:(\d{4})-(\d{2})$').firstMatch(payload);
  if (match == null) return null;
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  if (year == null || month == null) return null;
  if (year < 2000 || year > 2100 || month < 1 || month > 12) return null;
  return (year: year, month: month);
}

void routeNotificationTap(GoRouter router, String payload) {
  if (payload.startsWith('summary:')) {
    router.go('/summary');
    return;
  }
  final parsed = parseCheckinPayload(payload);
  if (parsed != null) {
    router.go('/checkin?year=${parsed.year}&month=${parsed.month}');
  }
}

GoRouter createRouter({required String initialLocation}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final shellNavigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/expenses',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ExpenseListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => ExpenseFormScreen(
                  initialOcrResult: state.extra as OcrResult?,
                ),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => ExpenseFormScreen(
                  expenseId: state.pathParameters['id'],
                ),
                routes: [
                  GoRoute(
                    path: 'receipt',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => ReceiptViewerScreen(
                      expenseId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/summary',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AnnualSummaryScreen(),
            ),
            routes: [
              GoRoute(
                path: 'audit',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final yearParam = state.uri.queryParameters['year'];
                  final year = yearParam != null
                      ? int.tryParse(yearParam)
                      : null;
                  return TaxReadinessAuditScreen(fiscalYear: year);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/tips',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TipsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'accountant',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const MyAccountantScreen(),
              ),
              GoRoute(
                path: 'backup',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const BackupRestoreScreen(),
              ),
              GoRoute(
                path: 'privacy',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const PrivacyPolicyScreen(),
              ),
              GoRoute(
                path: 'terms',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const TermsOfUseScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/camera',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => const MaterialPage(
          fullscreenDialog: true,
          child: CameraCaptureScreen(),
        ),
      ),
      GoRoute(
        path: '/receipts/archived',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ArchivedReceiptsScreen(),
      ),
      GoRoute(
        path: '/checkin',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final now = DateTime.now();
          final yearParam = int.tryParse(
            state.uri.queryParameters['year'] ?? '',
          );
          final monthParam = int.tryParse(
            state.uri.queryParameters['month'] ?? '',
          );
          final year =
              (yearParam != null && yearParam >= 2000 && yearParam <= 2100)
              ? yearParam
              : now.year;
          final month =
              (monthParam != null && monthParam >= 1 && monthParam <= 12)
              ? monthParam
              : now.month;
          return MonthlyCheckinScreen(year: year, month: month);
        },
      ),
      GoRoute(
        path: '/recurring',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecurringExpensesScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => RecurringExpenseFormScreen(
              recurringId: state.pathParameters['id'],
            ),
          ),
        ],
      ),
    ],
  );
}
