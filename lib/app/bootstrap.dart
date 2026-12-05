import 'dart:async';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/flavors.dart';
import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/diagnostics/diagnostic_log_service.dart';
import 'package:deduzai/core/widgets/release_error_fallback_widget.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final diagnostics = DiagnosticLogService();
  configureGlobalErrorHandlers(diagnostics);
  await initializeDateFormatting('pt_BR');

  final config = FlavorConfig.fromFlavor(flavor);
  final preloadContainer = ProviderContainer();
  final startup = await preloadStartupState(
    preloadContainer,
  ).whenComplete(preloadContainer.dispose);

  // The notification callback and MaterialApp use the same router instance.
  final container = ProviderContainer(
    overrides: [
      flavorConfigProvider.overrideWithValue(config),
      diagnosticLogServiceProvider.overrideWithValue(diagnostics),
      initialAppLockConfigProvider.overrideWithValue(startup.appLockConfig),
      initialOnboardingCompletedProvider.overrideWithValue(
        startup.onboardingCompleted,
      ),
    ],
  );
  try {
    final router = container.read(routerProvider);
    await NotificationService.initialize(
      onNotificationTap: (payload) => routeNotificationTap(router, payload),
    );
    if (startup.onboardingCompleted) {
      try {
        await container.read(notificationSchedulerProvider).scheduleAll();
      } on PlatformException catch (error) {
        debugPrint('Could not schedule startup notifications: ${error.code}');
      }
    }
  } on Object {
    container.dispose();
    rethrow;
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DeduzAiApp(),
    ),
  );
}

/// Reads persisted startup flags before the app renders its first frame.
Future<({InitialAppLockConfig appLockConfig, bool onboardingCompleted})>
preloadStartupState(ProviderContainer container) async {
  final settingsDao = container.read(appSettingsDaoProvider);
  final lockEnabled = await settingsDao.getValue(
    AppSettingsKeys.biometricLockEnabled,
  );
  final gracePeriod = await settingsDao.getValue(
    AppSettingsKeys.biometricGracePeriod,
  );
  final onboardingCompleted = await resolveOnboardingCompleted(
    settingsDao: settingsDao,
    expenseDao: container.read(expenseDaoProvider),
  );
  return (
    appLockConfig: InitialAppLockConfig(
      enabled: lockEnabled == 'true',
      gracePeriod: parseBiometricGracePeriod(gracePeriod),
    ),
    onboardingCompleted: onboardingCompleted,
  );
}

/// Registers global Flutter/Dart error handlers and release-mode build error
/// fallback UI backed by the local zero-telemetry [DiagnosticLogService].
void configureGlobalErrorHandlers(
  DiagnosticLogService diagnostics, {
  bool isReleaseMode = kReleaseMode,
}) {
  FlutterError.onError = (details) {
    unawaited(
      diagnostics.recordError(
        error: details.exception,
        stackTrace: details.stack,
        source: 'flutter_error',
      ),
    );
    if (!isReleaseMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      diagnostics.recordError(
        error: error,
        stackTrace: stack,
        source: 'platform_dispatcher',
      ),
    );
    return isReleaseMode;
  };

  ErrorWidget.builder = (details) {
    if (isReleaseMode) {
      return const ReleaseErrorFallbackWidget();
    }
    return ErrorWidget(details.exception);
  };
}

final flavorConfigProvider = Provider<FlavorConfig>(
  (ref) => throw UnimplementedError('flavorConfigProvider must be overridden'),
);
