import 'dart:async';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/cloud_fiscal_year_config_service.dart';
import 'package:deduzai/features/accountant_sync/data/lazy_firebase_initializer.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/expense_review_sync_service.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/domain/outbox_sync_engine.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/settings/domain/local_data_erasure_service.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalDataErasureService extends Mock
    implements LocalDataErasureService {}

class _MockAccountantLinkService extends Mock
    implements AccountantLinkService {}

class _MockAccountantAuthService extends Mock
    implements AccountantAuthService {}

class _MockExpenseReviewSyncService extends Mock
    implements ExpenseReviewSyncService {}

class _MockOutboxSyncEngine extends Mock implements OutboxSyncEngine {}

class _MockCloudFiscalYearConfigService extends Mock
    implements CloudFiscalYearConfigService {}

void main() {
  late _MockLocalDataErasureService mockErasureService;
  late _MockAccountantLinkService mockLinkService;
  late _MockAccountantAuthService mockAuthService;
  late _MockExpenseReviewSyncService mockReviewSyncService;

  final linkedAccountantInfo = AccountantLinkInfo(
    clientUid: 'client-123',
    activeAccountantId: 'acc-456',
    accountantName: 'Dra. Ana Contadora',
    accountantCrc: 'CRC-SP 123456/O-0',
    inviteCode: 'CONT123',
    consentVersion: '2026-01',
    consentAcceptedAt: DateTime(2026, 6),
    linkedAt: DateTime(2026, 6),
    status: AccountantLinkStatus.linked,
  );

  setUp(() {
    mockErasureService = _MockLocalDataErasureService();
    mockLinkService = _MockAccountantLinkService();
    mockAuthService = _MockAccountantAuthService();
    mockReviewSyncService = _MockExpenseReviewSyncService();

    when(() => mockErasureService.eraseAllData()).thenAnswer((_) async {});
    when(() => mockLinkService.deleteCloudAccount()).thenAnswer((_) async {});
    when(() => mockLinkService.unlinkAccountant()).thenAnswer((_) async {});
    when(
      () => mockAuthService.reauthenticateWithGoogle(),
    ).thenAnswer((_) async {});
    when(() => mockAuthService.signOut()).thenAnswer((_) async {});
    when(
      () => mockReviewSyncService.stopAndClearOnUnlink(),
    ).thenAnswer((_) async {});
    when(() => mockReviewSyncService.dispose()).thenAnswer((_) async {});
  });

  Future<ProviderContainer> pumpSettings(
    WidgetTester tester, {
    InitialAppLockConfig lockConfig = const InitialAppLockConfig(),
    AccountantLinkInfo linkInfo = const AccountantLinkInfo(),
  }) async {
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
          routes: [
            GoRoute(
              path: 'accountant',
              builder: (context, state) => const Scaffold(
                body: Center(child: Text('Tela Meu Contador')),
              ),
            ),
          ],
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
        accountantLinkServiceProvider.overrideWithValue(mockLinkService),
        accountantAuthServiceProvider.overrideWithValue(mockAuthService),
        expenseReviewSyncServiceProvider.overrideWithValue(
          mockReviewSyncService,
        ),
        accountantLinkStateProvider.overrideWith(
          (ref) => Stream.value(linkInfo),
        ),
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

  Future<void> scrollToTile(WidgetTester tester, String label) async {
    final tile = find.text(label);
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  group('unlinked local data erasure', () {
    testWidgets('cancelling at step 1 does not erase data', (tester) async {
      await pumpSettings(tester);
      await scrollToTile(tester, 'Apagar todos os dados');

      expect(find.text('Excluir conta na nuvem'), findsNothing);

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
      await scrollToTile(tester, 'Apagar todos os dados');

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

        await scrollToTile(tester, 'Apagar todos os dados');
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
  });

  group('Contador section in SettingsScreen', () {
    testWidgets(
      'displays unlinked status and navigates to /settings/accountant on tap',
      (tester) async {
        await pumpSettings(tester);

        expect(find.text('Contador'), findsOneWidget);
        expect(find.text('Meu Contador'), findsOneWidget);
        expect(
          find.text('Sincronize com seu contador usando código de convite'),
          findsOneWidget,
        );

        await tester.tap(find.text('Meu Contador'));
        await tester.pumpAndSettle();

        expect(find.text('Tela Meu Contador'), findsOneWidget);
      },
    );

    testWidgets('displays linked accountant name and CRC', (tester) async {
      await pumpSettings(tester, linkInfo: linkedAccountantInfo);

      expect(
        find.text('Dra. Ana Contadora • CRC-SP 123456/O-0'),
        findsOneWidget,
      );
    });

    testWidgets('displays expired-session prompt when auth is expired', (
      tester,
    ) async {
      await pumpSettings(
        tester,
        linkInfo: linkedAccountantInfo.copyWith(
          status: AccountantLinkStatus.authExpired,
        ),
      );

      expect(
        find.text('Sessão expirada — toque para reconectar'),
        findsOneWidget,
      );
    });
  });

  group('cloud account deletion flow', () {
    testWidgets(
      'cancelling at step 1 or step 2 leaves cloud account and local data '
      'untouched',
      (tester) async {
        await pumpSettings(tester, linkInfo: linkedAccountantInfo);
        await scrollToTile(tester, 'Excluir conta na nuvem');

        // Step 1 cancel.
        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();
        expect(find.text('Excluir conta na nuvem?'), findsOneWidget);
        expect(find.textContaining('southamerica-east1'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        verifyNever(() => mockLinkService.deleteCloudAccount());
        verifyNever(() => mockReviewSyncService.stopAndClearOnUnlink());
        verifyNever(() => mockErasureService.eraseAllData());

        // Step 2 cancel.
        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        expect(
          find.text('Confirmar exclusão permanente da conta'),
          findsOneWidget,
        );

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        verifyNever(() => mockLinkService.deleteCloudAccount());
        verifyNever(() => mockReviewSyncService.stopAndClearOnUnlink());
        verifyNever(() => mockErasureService.eraseAllData());
      },
    );

    testWidgets(
      'confirming cloud account deletion keeps local data by default',
      (tester) async {
        await pumpSettings(tester, linkInfo: linkedAccountantInfo);
        await scrollToTile(tester, 'Excluir conta na nuvem');

        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();

        // Checkbox defaults to unchecked (keep local data).
        final checkbox = tester.widget<CheckboxListTile>(
          find.byType(CheckboxListTile),
        );
        expect(checkbox.value, isFalse);

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, 'Excluir conta na nuvem'),
        );
        await tester.pumpAndSettle();

        verify(() => mockLinkService.deleteCloudAccount()).called(1);
        verify(() => mockReviewSyncService.stopAndClearOnUnlink()).called(1);
        verifyNever(() => mockErasureService.eraseAllData());

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(
          find.text(
            'Conta na nuvem excluída. Seus dados locais foram mantidos.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'confirming cloud account deletion with local erasure clears device and '
      'navigates to /onboarding',
      (tester) async {
        final container = await pumpSettings(
          tester,
          linkInfo: linkedAccountantInfo,
          lockConfig: const InitialAppLockConfig(enabled: true),
        );
        await scrollToTile(tester, 'Excluir conta na nuvem');

        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.text('Também apagar despesas e comprovantes deste dispositivo'),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, 'Excluir conta na nuvem'),
        );
        await tester.pumpAndSettle();

        verify(() => mockLinkService.deleteCloudAccount()).called(1);
        verify(() => mockReviewSyncService.stopAndClearOnUnlink()).called(1);
        verify(() => mockErasureService.eraseAllData()).called(1);
        expect(container.read(appLockControllerProvider).enabled, isFalse);
        expect(find.text('Onboarding inicial'), findsOneWidget);
        expect(
          find.text('Conta na nuvem e dados locais apagados definitivamente.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'stale session triggers re-authentication sheet and retries deletion '
      'cleanly',
      (tester) async {
        var attempts = 0;
        when(() => mockLinkService.deleteCloudAccount()).thenAnswer((_) async {
          attempts++;
          if (attempts == 1) {
            throw const RequiresRecentLoginException();
          }
        });

        await pumpSettings(tester, linkInfo: linkedAccountantInfo);
        await scrollToTile(tester, 'Excluir conta na nuvem');

        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, 'Excluir conta na nuvem'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirmar identidade'), findsOneWidget);
        verifyNever(() => mockReviewSyncService.stopAndClearOnUnlink());

        await tester.tap(find.text('Continuar com o Google'));
        await tester.pumpAndSettle();

        verify(() => mockAuthService.reauthenticateWithGoogle()).called(1);
        verify(() => mockLinkService.deleteCloudAccount()).called(2);
        verify(() => mockReviewSyncService.stopAndClearOnUnlink()).called(1);
        verifyNever(() => mockErasureService.eraseAllData());
        expect(
          find.text(
            'Conta na nuvem excluída. Seus dados locais foram mantidos.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'cancelling re-authentication aborts without retrying deletion or '
      'clearing local state',
      (tester) async {
        when(
          () => mockLinkService.deleteCloudAccount(),
        ).thenThrow(const RequiresRecentLoginException());

        await pumpSettings(tester, linkInfo: linkedAccountantInfo);
        await scrollToTile(tester, 'Excluir conta na nuvem');

        await tester.tap(find.text('Excluir conta na nuvem'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, 'Excluir conta na nuvem'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirmar identidade'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        verify(() => mockLinkService.deleteCloudAccount()).called(1);
        verifyNever(() => mockAuthService.reauthenticateWithGoogle());
        verifyNever(() => mockReviewSyncService.stopAndClearOnUnlink());
        verifyNever(() => mockErasureService.eraseAllData());
        expect(find.byType(SettingsScreen), findsOneWidget);
      },
    );
  });

  group('linked full data erasure options', () {
    testWidgets(
      'offers cloud+local vs local-only choices and executes cloud+local '
      'deletion',
      (tester) async {
        final container = await pumpSettings(
          tester,
          linkInfo: linkedAccountantInfo,
          lockConfig: const InitialAppLockConfig(enabled: true),
        );
        await scrollToTile(tester, 'Apagar todos os dados');

        await tester.tap(find.text('Apagar todos os dados'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Dra. Ana Contadora'), findsWidgets);
        expect(
          find.text('Apagar conta na nuvem e dados locais'),
          findsOneWidget,
        );
        expect(
          find.text('Desconectar e apagar só este dispositivo'),
          findsOneWidget,
        );

        await tester.tap(find.text('Apagar conta na nuvem e dados locais'));
        await tester.pumpAndSettle();

        // Two-step cloud deletion confirmation without keep-local checkbox.
        expect(find.text('Excluir conta na nuvem?'), findsOneWidget);
        expect(find.byType(CheckboxListTile), findsNothing);
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, 'Excluir conta na nuvem'),
        );
        await tester.pumpAndSettle();

        verify(() => mockLinkService.deleteCloudAccount()).called(1);
        verify(() => mockReviewSyncService.stopAndClearOnUnlink()).called(1);
        verify(() => mockErasureService.eraseAllData()).called(1);
        expect(container.read(appLockControllerProvider).enabled, isFalse);
        expect(find.text('Onboarding inicial'), findsOneWidget);
      },
    );

    testWidgets(
      'local-only choice unlinks, signs out best-effort, and wipes local data',
      (tester) async {
        when(
          () => mockLinkService.unlinkAccountant(),
        ).thenThrow(Exception('offline'));

        final container = await pumpSettings(
          tester,
          linkInfo: linkedAccountantInfo,
          lockConfig: const InitialAppLockConfig(enabled: true),
        );
        await scrollToTile(tester, 'Apagar todos os dados');

        await tester.tap(find.text('Apagar todos os dados'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.text('Desconectar e apagar só este dispositivo'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirmar exclusão permanente'), findsOneWidget);
        await tester.tap(find.text('Apagar tudo permanentemente'));
        await tester.pumpAndSettle();

        verify(() => mockReviewSyncService.stopAndClearOnUnlink()).called(1);
        verify(() => mockLinkService.unlinkAccountant()).called(1);
        verify(() => mockAuthService.signOut()).called(1);
        verify(() => mockErasureService.eraseAllData()).called(1);
        verifyNever(() => mockLinkService.deleteCloudAccount());
        expect(container.read(appLockControllerProvider).enabled, isFalse);
        expect(find.text('Onboarding inicial'), findsOneWidget);
        expect(
          find.text('Todos os dados locais foram apagados.'),
          findsOneWidget,
        );
      },
    );
  });

  test('app router registers /settings/accountant route', () {
    final router = createRouter(initialLocation: '/expenses');
    addTearDown(router.dispose);
    final matches = router.configuration.findMatch(
      Uri.parse('/settings/accountant'),
    );
    expect(matches.matches, isNotEmpty);
    expect(matches.fullPath, '/settings/accountant');
  });

  group('DeduzAiApp accountant sync lifecycle coordinator', () {
    testWidgets(
      'executes zero sync calls while unlinked and syncs on link & resume',
      (tester) async {
        await initializeDateFormatting('pt_BR');
        LazyFirebaseInitializer.resetForTesting();

        final db = AppDatabase.forTesting(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        );
        addTearDown(db.close);

        final mockOutboxEngine = _MockOutboxSyncEngine();
        final mockFiscalConfigService = _MockCloudFiscalYearConfigService();
        final linkController = StreamController<AccountantLinkInfo>.broadcast();
        addTearDown(linkController.close);

        when(mockReviewSyncService.startListening).thenAnswer(
          (_) async {},
        );
        when(mockOutboxEngine.flush).thenAnswer(
          (_) async => const OutboxFlushResult(
            syncedCount: 0,
            failedCount: 0,
            authExpired: false,
          ),
        );
        when(() => mockFiscalConfigService.refreshIfLinked(any())).thenAnswer(
          (_) async => null,
        );

        final initializer = LazyFirebaseInitializer();
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            lazyFirebaseInitializerProvider.overrideWithValue(initializer),
            accountantLinkStateProvider.overrideWith(
              (ref) => linkController.stream,
            ),
            expenseReviewSyncServiceProvider.overrideWithValue(
              mockReviewSyncService,
            ),
            outboxSyncEngineProvider.overrideWithValue(mockOutboxEngine),
            cloudFiscalYearConfigServiceProvider.overrideWithValue(
              mockFiscalConfigService,
            ),
            initialOnboardingCompletedProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const DeduzAiApp(),
          ),
        );
        linkController.add(const AccountantLinkInfo());
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(initializer.isInitialized, isFalse);
        verifyNever(mockReviewSyncService.startListening);
        verifyNever(mockOutboxEngine.flush);
        verifyNever(() => mockFiscalConfigService.refreshIfLinked(any()));

        // Transitioning to linked triggers review listener, outbox flush, and
        // fiscal config refresh for the current year.
        linkController.add(linkedAccountantInfo);
        await tester.pump();

        verify(mockReviewSyncService.startListening).called(1);
        verify(mockOutboxEngine.flush).called(1);
        verify(
          () => mockFiscalConfigService.refreshIfLinked(DateTime.now().year),
        ).called(1);

        // Resuming while linked runs another sync pass.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        verify(mockReviewSyncService.startListening).called(1);
        verify(mockOutboxEngine.flush).called(1);
        verify(
          () => mockFiscalConfigService.refreshIfLinked(DateTime.now().year),
        ).called(1);

        // Transitioning back to unlinked prevents further resume calls.
        linkController.add(const AccountantLinkInfo());
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        verifyNoMoreInteractions(mockReviewSyncService);
        verifyNoMoreInteractions(mockOutboxEngine);
        verifyNoMoreInteractions(mockFiscalConfigService);
      },
    );
  });
}

class _FakeOnboardingController extends OnboardingController {
  @override
  Future<bool> build() async => true;
}
