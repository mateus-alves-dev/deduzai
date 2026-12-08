import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/data/lazy_firebase_initializer.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_form_sheet.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

class _MockAccountantAuthGateway extends Mock
    implements AccountantAuthGateway {}

class _MockAccountantFunctionsGateway extends Mock
    implements AccountantFunctionsGateway {}

void main() {
  late AppDatabase db;
  late _MockNotificationService notificationService;
  late _MockNotificationScheduler notificationScheduler;
  late _MockAccountantAuthGateway authGateway;
  late _MockAccountantFunctionsGateway functionsGateway;

  setUp(() {
    LazyFirebaseInitializer.resetForTesting();
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    notificationService = _MockNotificationService();
    notificationScheduler = _MockNotificationScheduler();
    authGateway = _MockAccountantAuthGateway();
    functionsGateway = _MockAccountantFunctionsGateway();

    when(
      () => notificationService.checkPermission(),
    ).thenAnswer((_) async => false);
    when(
      () => notificationService.requestPermission(),
    ).thenAnswer((_) async => true);
    when(() => notificationScheduler.scheduleAll()).thenAnswer((_) async {});
  });

  tearDown(() => db.close());

  GoRouter buildTestRouter({
    Future<bool> Function(BuildContext)? linkAccountantFlow,
  }) {
    return GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (context, state) =>
              OnboardingScreen(linkAccountantFlow: linkAccountantFlow),
        ),
        GoRoute(
          path: '/expenses',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Lista de gastos'))),
          routes: [
            GoRoute(
              path: 'new',
              builder: (context, state) => Scaffold(
                appBar: AppBar(title: const Text('Novo gasto')),
                body: const Center(child: Text('Formulário de gasto')),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget buildApp(GoRouter router) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notificationService),
        notificationSchedulerProvider.overrideWithValue(notificationScheduler),
        accountantAuthGatewayProvider.overrideWithValue(authGateway),
        accountantFunctionsGatewayProvider.overrideWithValue(functionsGateway),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  Future<void> runOnboarding(
    WidgetTester tester,
    Future<void> Function() body, {
    Future<bool> Function(BuildContext)? linkAccountantFlow,
  }) async {
    final router = buildTestRouter(linkAccountantFlow: linkAccountantFlow);
    try {
      await tester.pumpWidget(buildApp(router));
      await tester.pumpAndSettle();
      await body();
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  }

  void testOnboarding(
    String description,
    Future<void> Function(WidgetTester) body,
  ) {
    testWidgets(description, (tester) async {
      await runOnboarding(tester, () async {
        await body(tester);
        verifyZeroInteractions(authGateway);
        verifyZeroInteractions(functionsGateway);
        expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);
      });
    });
  }

  testOnboarding(
    'completes full 4-step flow and navigates to /expenses/new with '
    '/expenses on the back stack',
    (tester) async {
      // Step 1: Welcome
      expect(find.byTooltip('Voltar'), findsNothing);
      expect(find.text('Pular'), findsOneWidget);
      expect(find.textContaining('Saúde'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);

      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Step 2: Reminders (defaults to Mensal + Manhã 8h)
      expect(find.byTooltip('Voltar'), findsOneWidget);
      expect(find.text('Frequência'), findsOneWidget);
      expect(find.text('Horário'), findsOneWidget);
      expect(find.text('Mensal'), findsOneWidget);
      expect(find.text('Manhã 8h'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
        'monthly',
      );
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderTimeOfDay),
        'morning',
      );
      verify(() => notificationService.requestPermission()).called(1);
      verify(() => notificationScheduler.scheduleAll()).called(1);

      // Step 3: Dependents (proceed with 0 dependents)
      expect(find.text('Adicionar dependente'), findsOneWidget);

      // Test back button from step 3 -> step 2 -> step 3
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.text('Frequência'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar dependente'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Step 4: Ready
      expect(find.text('Tudo pronto!'), findsOneWidget);
      expect(find.text('Registrar primeiro gasto'), findsOneWidget);
      expect(find.text('Explorar o app'), findsOneWidget);

      await tester.tap(find.text('Registrar primeiro gasto'));
      await tester.pumpAndSettle();

      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(find.text('Formulário de gasto'), findsOneWidget);

      // Back from /expenses/new returns to /expenses.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Lista de gastos'), findsOneWidget);
    },
  );

  testOnboarding(
    'Explorar o app on step 4 marks completed and navigates to /expenses',
    (tester) async {
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Explorar o app'));
      await tester.pumpAndSettle();

      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(find.text('Lista de gastos'), findsOneWidget);
    },
  );

  testOnboarding(
    'skipping on step 1 persists completion and navigates to /expenses',
    (tester) async {
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();

      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(find.text('Lista de gastos'), findsOneWidget);
    },
  );

  testOnboarding(
    'advances cleanly on step 2 when notification permission is denied',
    (tester) async {
      when(
        () => notificationService.requestPermission(),
      ).thenAnswer((_) async => false);

      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Semanal'));
      await tester.pumpAndSettle();
      final eveningOption = find.text('Noite 20h');
      await tester.ensureVisible(eveningOption);
      await tester.tap(eveningOption);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Advanced cleanly to step 3 while preserving chosen preferences.
      expect(find.text('Adicionar dependente'), findsOneWidget);
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
        'weekly',
      );
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderTimeOfDay),
        'evening',
      );
      verifyNever(() => notificationScheduler.scheduleAll());

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedButton<ReminderFrequency>>(
              find.byType(SegmentedButton<ReminderFrequency>),
            )
            .selected,
        {ReminderFrequency.weekly},
      );
      expect(
        tester
            .widget<SegmentedButton<ReminderTimeOfDay>>(
              find.byType(SegmentedButton<ReminderTimeOfDay>),
            )
            .selected,
        {ReminderTimeOfDay.evening},
      );
    },
  );

  testOnboarding(
    'selecting Desativado on step 2 hides Horário and skips permission prompt',
    (tester) async {
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Desativado'));
      await tester.pumpAndSettle();

      expect(find.text('Horário'), findsNothing);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Adicionar dependente'), findsOneWidget);
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
        'none',
      );
      verifyNever(() => notificationService.requestPermission());
      verify(() => notificationScheduler.scheduleAll()).called(1);
    },
  );

  testOnboarding(
    'opens DependentFormSheet, displays added dependent live, and preserves '
    'saved preferences and dependents when skipping mid-flow',
    (tester) async {
      // Step 1 -> Step 2
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Save daily reminder on Step 2 -> Step 3
      await tester.tap(find.text('Diário'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Tap Adicionar dependente -> opens DependentFormSheet
      await tester.tap(find.text('Adicionar dependente'));
      await tester.pumpAndSettle();
      expect(find.byType(DependentFormSheet), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Lucas Silva');
      await tester.tap(find.text('Selecionar data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentFormSheet), findsNothing);
      expect(find.text('Lucas Silva'), findsOneWidget);
      expect(find.textContaining('01/01/'), findsOneWidget);

      // Skip mid-flow on Step 3
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();

      expect(find.text('Lista de gastos'), findsOneWidget);
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
        'daily',
      );
      final dependents = await db.dependentsDao.getAll();
      expect(dependents.map((d) => d.name), contains('Lucas Silva'));
    },
  );

  testOnboarding(
    'step 1 displays Tenho código de contador alongside Começar and Pular',
    (tester) async {
      expect(find.widgetWithText(FilledButton, 'Começar'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Tenho código de contador'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextButton, 'Pular'), findsOneWidget);
      verifyZeroInteractions(authGateway);
      verifyZeroInteractions(functionsGateway);
      expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);
    },
  );

  testOnboarding(
    'organic Começar path executes zero auth or accountant link calls',
    (tester) async {
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      expect(find.text('Frequência'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar dependente'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Tudo pronto!'), findsOneWidget);

      await tester.tap(find.text('Explorar o app'));
      await tester.pumpAndSettle();

      expect(find.text('Lista de gastos'), findsOneWidget);
      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(await db.accountantLinkDao.getState(), isNull);
      verifyZeroInteractions(authGateway);
      verifyZeroInteractions(functionsGateway);
      expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);
    },
  );

  testWidgets(
    'completing Tenho código de contador advances to step 2 and preserves '
    'saved link state when skipping mid-flow',
    (tester) async {
      var linkFlowCalls = 0;
      await runOnboarding(
        tester,
        () async {
          await tester.tap(find.text('Tenho código de contador'));
          await tester.pumpAndSettle();

          expect(linkFlowCalls, 1);
          expect(find.text('Frequência'), findsOneWidget);
          expect(find.byTooltip('Voltar'), findsOneWidget);

          // Backward navigation from step 2 returns to step 1 and forward.
          await tester.tap(find.byTooltip('Voltar'));
          await tester.pumpAndSettle();
          expect(find.text('Começar'), findsOneWidget);

          await tester.tap(find.text('Começar'));
          await tester.pumpAndSettle();
          expect(find.text('Frequência'), findsOneWidget);

          // Skipping mid-flow preserves saved accountant link state.
          await tester.tap(find.text('Pular'));
          await tester.pumpAndSettle();

          expect(find.text('Lista de gastos'), findsOneWidget);
          expect(
            await db.appSettingsDao.getValue(
              AppSettingsKeys.onboardingCompleted,
            ),
            'true',
          );
          final linkState = await db.accountantLinkDao.getState();
          expect(linkState, isNotNull);
          expect(linkState!.status, AccountantLinkStatusValues.linked);
          expect(linkState.activeAccountantId, 'acc-silva');
          expect(linkState.accountantName, 'Escritório Silva');
          expect(linkState.inviteCode, 'DEDUZ-SILVA');
        },
        linkAccountantFlow: (_) async {
          linkFlowCalls++;
          await db.accountantLinkDao.upsertState(
            AccountantLinkStateCompanion(
              id: const Value(1),
              clientUid: const Value('client-uid-1'),
              activeAccountantId: const Value('acc-silva'),
              accountantName: const Value('Escritório Silva'),
              accountantCrc: const Value('CRC-SP-123456'),
              inviteCode: const Value('DEDUZ-SILVA'),
              consentVersion: const Value('2026-01'),
              consentAcceptedAt: Value(DateTime(2026, 4, 10)),
              linkedAt: Value(DateTime(2026, 4, 10)),
              status: const Value(AccountantLinkStatusValues.linked),
            ),
          );
          return true;
        },
      );
    },
  );

  testWidgets(
    'cancelling Tenho código de contador keeps user on step 1 with zero '
    'state or network changes',
    (tester) async {
      var linkFlowCalls = 0;
      await runOnboarding(
        tester,
        () async {
          await tester.tap(find.text('Tenho código de contador'));
          await tester.pumpAndSettle();

          expect(linkFlowCalls, 1);
          expect(find.text('Começar'), findsOneWidget);
          expect(find.text('Tenho código de contador'), findsOneWidget);
          expect(find.text('Frequência'), findsNothing);
          expect(find.byTooltip('Voltar'), findsNothing);
          expect(await db.accountantLinkDao.getState(), isNull);
          expect(
            await db.appSettingsDao.getValue(
              AppSettingsKeys.onboardingCompleted,
            ),
            isNull,
          );
          verifyZeroInteractions(authGateway);
          verifyZeroInteractions(functionsGateway);
          expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);

          // User can still proceed organically after cancelling linking.
          await tester.tap(find.text('Começar'));
          await tester.pumpAndSettle();
          expect(find.text('Frequência'), findsOneWidget);
        },
        linkAccountantFlow: (_) async {
          linkFlowCalls++;
          return false;
        },
      );
    },
  );
}
