import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/growth/data/growth_share_service.dart';
import 'package:deduzai/features/growth/presentation/providers/growth_providers.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  Future<void> pumpSettings(
    WidgetTester tester, {
    required GrowthShareService shareService,
  }) async {
    final container = ProviderContainer(
      overrides: [
        growthShareServiceProvider.overrideWithValue(shareService),
        initialAppLockConfigProvider.overrideWithValue(
          const InitialAppLockConfig(),
        ),
        reminderFrequencyProvider.overrideWith(
          (ref) async => ReminderFrequency.monthly,
        ),
        reminderTimeOfDayProvider.overrideWith(
          (ref) async => ReminderTimeOfDay.morning,
        ),
        themeModeProvider.overrideWith((ref) async => ThemeMode.system),
        appVersionProvider.overrideWith((ref) async => '1.0.0'),
        lastBackupAtProvider.overrideWith((ref) async => null),
        monthlyReminderEnabledProvider.overrideWith((ref) async => true),
        notificationBannerShouldShowProvider.overrideWith((ref) async => false),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollToInviteTile(WidgetTester tester) async {
    final tile = find.text('Indicar o DeduzAí');
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  group('SettingsScreen direct invite', () {
    testWidgets(
      'displays "Indicar o DeduzAí" and shares invite UTM message on tap',
      (tester) async {
        ShareParams? captured;
        final service = GrowthShareService(
          shareInvoker: (params) async {
            captured = params;
          },
        );

        await pumpSettings(tester, shareService: service);
        await scrollToInviteTile(tester);

        expect(find.text('Indicar o DeduzAí'), findsOneWidget);

        await tester.tap(find.text('Indicar o DeduzAí'));
        await tester.pumpAndSettle();

        expect(captured, isNotNull);
        expect(captured!.text, contains('utm_source=app_share'));
        expect(captured!.text, contains('utm_medium=invite'));
        expect(captured!.text, contains('utm_campaign=invite_settings'));
        expect(captured!.subject, AppGrowthConfig.inviteShareSubject);
        expect(captured!.sharePositionOrigin, isNotNull);
        expect(captured!.sharePositionOrigin!.isEmpty, isFalse);
      },
    );

    testWidgets('shows Portuguese error SnackBar when invite share fails', (
      tester,
    ) async {
      final service = GrowthShareService(
        shareInvoker: (_) async => throw Exception('platform share failed'),
      );

      await pumpSettings(tester, shareService: service);
      await scrollToInviteTile(tester);

      await tester.tap(find.text('Indicar o DeduzAí'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Não foi possível abrir o compartilhamento. Tente novamente.',
        ),
        findsOneWidget,
      );
    });
  });
}
