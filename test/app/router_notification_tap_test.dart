import 'dart:async';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/bootstrap.dart';
import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/monthly_checkin/presentation/screens/monthly_checkin_screen.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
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

  group('parseCheckinPayload', () {
    test('parses valid checkin:YYYY-MM payloads', () {
      expect(
        parseCheckinPayload('checkin:2026-11'),
        (year: 2026, month: 11),
      );
      expect(
        parseCheckinPayload('checkin:2027-01'),
        (year: 2027, month: 1),
      );
    });

    test('rejects malformed or out-of-range payloads', () {
      expect(parseCheckinPayload('checkin:2026-13'), isNull);
      expect(parseCheckinPayload('checkin:2026-00'), isNull);
      expect(parseCheckinPayload('checkin:abc'), isNull);
      expect(parseCheckinPayload('checkin:'), isNull);
      expect(parseCheckinPayload('checkin:2026-1'), isNull);
      expect(parseCheckinPayload('summary:2026'), isNull);
    });
  });

  group('routeNotificationTap', () {
    testWidgets('routes valid checkin:YYYY-MM payload to MonthlyCheckinScreen',
        (tester) async {
      await db.appSettingsDao.setValue(
        AppSettingsKeys.onboardingCompleted,
        'true',
      );
      final container = await createAppContainer();
      final router = container.read(routerProvider);

      routeNotificationTap(router, 'checkin:2026-11');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DeduzAiApp(),
        ),
      );
      await tester.pump();

      final uri = router.routeInformationProvider.value.uri;
      expect(uri.path, '/checkin');
      expect(uri.queryParameters['year'], '2026');
      expect(uri.queryParameters['month'], '11');
      expect(find.byType(MonthlyCheckinScreen), findsOneWidget);
      expect(find.text('Novembro/2026'), findsOneWidget);
    });

    testWidgets('ignores malformed checkin payloads without throwing',
        (tester) async {
      await db.appSettingsDao.setValue(
        AppSettingsKeys.onboardingCompleted,
        'true',
      );
      final container = await createAppContainer();
      final router = container.read(routerProvider);

      routeNotificationTap(router, 'checkin:2026-13');
      routeNotificationTap(router, 'checkin:abc');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DeduzAiApp(),
        ),
      );
      await tester.pump();

      expect(router.routeInformationProvider.value.uri.path, '/expenses');
      expect(find.byType(MonthlyCheckinScreen), findsNothing);
    });

    testWidgets('biometric lock gates cold check-in notification launch',
        (tester) async {
      await db.appSettingsDao.setValue(
        AppSettingsKeys.onboardingCompleted,
        'true',
      );
      await db.appSettingsDao.setValue(
        AppSettingsKeys.biometricLockEnabled,
        'true',
      );
      final authCompleter = Completer<BiometricAuthResult>();
      when(() => authService.authenticate())
          .thenAnswer((_) => authCompleter.future);

      final container = await createAppContainer();
      final router = container.read(routerProvider);

      routeNotificationTap(router, 'checkin:2026-12');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DeduzAiApp(),
        ),
      );

      expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
      expect(find.byType(MonthlyCheckinScreen), findsNothing);

      authCompleter.complete(BiometricAuthResult.success);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_lock_screen')), findsNothing);
      expect(find.byType(MonthlyCheckinScreen), findsOneWidget);
      expect(find.text('Dezembro/2026'), findsOneWidget);
    });
  });
}
