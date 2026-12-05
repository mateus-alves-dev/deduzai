import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_form_sheet.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late AppDatabase db;
  late _MockNotificationService notificationService;
  late _MockNotificationScheduler notificationScheduler;

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    notificationService = _MockNotificationService();
    notificationScheduler = _MockNotificationScheduler();

    when(
      () => notificationService.checkPermission(),
    ).thenAnswer((_) async => false);
    when(
      () => notificationService.requestPermission(),
    ).thenAnswer((_) async => true);
    when(() => notificationScheduler.scheduleAll()).thenAnswer((_) async {});
  });

  tearDown(() => db.close());

  GoRouter buildTestRouter() {
    return GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(),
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
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  void testOnboarding(
    String description,
    Future<void> Function(WidgetTester) body,
  ) {
    testWidgets(description, (tester) async {
      final router = buildTestRouter();
      try {
        await tester.pumpWidget(buildApp(router));
        await tester.pumpAndSettle();
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
      }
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
}
