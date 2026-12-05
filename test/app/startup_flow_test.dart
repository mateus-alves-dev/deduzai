import 'dart:async';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/app_shell.dart';
import 'package:deduzai/app/bootstrap.dart';
import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/annual_summary/presentation/screens/annual_summary_screen.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/expense_list/presentation/screens/expense_list_screen.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockBiometricAuthService extends Mock implements BiometricAuthService {}

void main() {
  late AppDatabase db;
  late _MockBiometricAuthService authService;

  setUpAll(() => initializeDateFormatting('pt_BR'));

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    authService = _MockBiometricAuthService();
  });

  tearDown(() => db.close());

  Future<ProviderContainer> createAppContainer() async {
    final preloadContainer = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final startup = await preloadStartupState(
      preloadContainer,
    ).whenComplete(preloadContainer.dispose);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        biometricAuthServiceProvider.overrideWithValue(authService),
        initialAppLockConfigProvider.overrideWithValue(startup.appLockConfig),
        initialOnboardingCompletedProvider.overrideWithValue(
          startup.onboardingCompleted,
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Widget app(ProviderContainer container) => UncontrolledProviderScope(
    container: container,
    child: const DeduzAiApp(),
  );

  const lockScreen = Key('app_lock_screen');

  testWidgets('fresh install opens onboarding outside the app shell', (
    tester,
  ) async {
    final container = await createAppContainer();
    await tester.pumpWidget(app(container));

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(find.byType(ExpenseListScreen), findsNothing);
    expect(find.byKey(lockScreen), findsNothing);
    verifyZeroInteractions(authService);
  });

  testWidgets('a completed installation opens the expense list directly', (
    tester,
  ) async {
    await db.appSettingsDao.setValue(
      AppSettingsKeys.onboardingCompleted,
      'true',
    );
    final container = await createAppContainer();
    await tester.pumpWidget(app(container));

    expect(find.byType(ExpenseListScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byKey(lockScreen), findsNothing);
    verifyZeroInteractions(authService);
  });

  testWidgets('upgrade backfills onboarding even with only deleted expenses', (
    tester,
  ) async {
    final date = DateTime(2026, 5, 12);
    await db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: 'existing-expense',
        date: date,
        category: 'saude',
        amountInCents: 10000,
        description: 'Consulta',
        createdAt: date,
      ),
    );
    await db.expenseDao.softDelete('existing-expense');

    final container = await createAppContainer();
    await tester.pumpWidget(app(container));

    expect(find.byType(ExpenseListScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(
      await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
      'true',
    );
  });

  testWidgets('cold launch conceals expenses on the first frame', (
    tester,
  ) async {
    await db.appSettingsDao.setValue(
      AppSettingsKeys.onboardingCompleted,
      'true',
    );
    await db.appSettingsDao.setValue(
      AppSettingsKeys.biometricLockEnabled,
      'true',
    );
    await db.appSettingsDao.setValue(
      AppSettingsKeys.biometricGracePeriod,
      'fiveMinutes',
    );
    final authentication = Completer<BiometricAuthResult>();
    when(
      () => authService.authenticate(),
    ).thenAnswer((_) => authentication.future);
    final container = await createAppContainer();

    await tester.pumpWidget(app(container));
    expect(find.byKey(lockScreen), findsOneWidget);
    expect(find.byType(ExpenseListScreen), findsNothing);
    expect(
      container.read(appLockControllerProvider).gracePeriod,
      BiometricGracePeriod.fiveMinutes,
    );
    verify(() => authService.authenticate()).called(1);

    authentication.complete(BiometricAuthResult.success);
    await tester.pumpAndSettle();
    expect(find.byKey(lockScreen), findsNothing);
    expect(find.byType(ExpenseListScreen), findsOneWidget);
  });

  testWidgets('notification launch reveals its destination after unlock', (
    tester,
  ) async {
    await db.appSettingsDao.setValue(
      AppSettingsKeys.onboardingCompleted,
      'true',
    );
    await db.appSettingsDao.setValue(
      AppSettingsKeys.biometricLockEnabled,
      'true',
    );
    final authentication = Completer<BiometricAuthResult>();
    when(
      () => authService.authenticate(),
    ).thenAnswer((_) => authentication.future);
    final container = await createAppContainer();
    final router = container.read(routerProvider);

    routeNotificationTap(router, 'summary:2025');
    await tester.pumpWidget(app(container));

    expect(find.byKey(lockScreen), findsOneWidget);
    expect(find.byType(AnnualSummaryScreen), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, '/summary');

    authentication.complete(BiometricAuthResult.success);
    await tester.pump();
    expect(find.byKey(lockScreen), findsNothing);
    expect(find.byType(AnnualSummaryScreen), findsOneWidget);
  });
}
