import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/settings/domain/local_data_erasure_service.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalDataErasureService extends Mock
    implements LocalDataErasureService {}

void main() {
  late _MockLocalDataErasureService mockErasureService;

  setUp(() {
    mockErasureService = _MockLocalDataErasureService();
    when(() => mockErasureService.eraseAllData()).thenAnswer((_) async {});
  });

  Future<ProviderContainer> pumpSettings(
    WidgetTester tester, {
    InitialAppLockConfig lockConfig = const InitialAppLockConfig(),
  }) async {
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Onboarding inicial')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    final container = ProviderContainer(
      overrides: [
        localDataErasureServiceProvider.overrideWithValue(mockErasureService),
        initialAppLockConfigProvider.overrideWithValue(lockConfig),
        reminderFrequencyProvider.overrideWith(
          (ref) async => ReminderFrequency.monthly,
        ),
        reminderTimeOfDayProvider.overrideWith(
          (ref) async => ReminderTimeOfDay.morning,
        ),
        themeModeProvider.overrideWith((ref) async => ThemeMode.system),
        appVersionProvider.overrideWith((ref) async => '0.1.0'),
        lastBackupAtProvider.overrideWith((ref) async => null),
        monthlyReminderEnabledProvider.overrideWith((ref) async => true),
        notificationBannerShouldShowProvider.overrideWith((ref) async => false),
        onboardingControllerProvider.overrideWith(
          _FakeOnboardingController.new,
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> scrollToEraseTile(WidgetTester tester) async {
    final eraseTile = find.text('Apagar todos os dados');
    await tester.scrollUntilVisible(
      eraseTile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('cancelling at step 1 does not erase data', (tester) async {
    await pumpSettings(tester);
    await scrollToEraseTile(tester);

    await tester.tap(find.text('Apagar todos os dados'));
    await tester.pumpAndSettle();

    expect(find.text('Apagar todos os dados?'), findsOneWidget);
    expect(find.textContaining('backup local'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => mockErasureService.eraseAllData());
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Onboarding inicial'), findsNothing);
  });

  testWidgets('cancelling at step 2 does not erase data', (tester) async {
    await pumpSettings(tester);
    await scrollToEraseTile(tester);

    await tester.tap(find.text('Apagar todos os dados'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmar exclusão permanente'), findsOneWidget);
    expect(find.text('Apagar tudo permanentemente'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => mockErasureService.eraseAllData());
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Onboarding inicial'), findsNothing);
  });

  testWidgets(
    'confirming both steps erases data, resets biometric lock, navigates to '
    '/onboarding, and displays confirmation feedback',
    (tester) async {
      final container = await pumpSettings(
        tester,
        lockConfig: const InitialAppLockConfig(
          enabled: true,
          gracePeriod: BiometricGracePeriod.fiveMinutes,
        ),
      );

      expect(container.read(appLockControllerProvider).enabled, isTrue);

      await scrollToEraseTile(tester);
      await tester.tap(find.text('Apagar todos os dados'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apagar tudo permanentemente'));
      await tester.pumpAndSettle();

      verify(() => mockErasureService.eraseAllData()).called(1);

      final lockState = container.read(appLockControllerProvider);
      expect(lockState.enabled, isFalse);
      expect(lockState.isLocked, isFalse);
      expect(lockState.isPrivacyOverlayVisible, isFalse);
      expect(lockState.gracePeriod, BiometricGracePeriod.immediate);

      expect(find.text('Onboarding inicial'), findsOneWidget);
      expect(
        find.text('Todos os dados locais foram apagados.'),
        findsOneWidget,
      );
    },
  );
}

class _FakeOnboardingController extends OnboardingController {
  @override
  Future<bool> build() async => true;
}
