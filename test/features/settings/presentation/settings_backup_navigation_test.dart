import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/backup/presentation/screens/backup_restore_screen.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets(
    'navigates from SettingsScreen Dados section to BackupRestoreScreen',
    (tester) async {
      final testRouter = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'backup',
                builder: (context, state) => const BackupRestoreScreen(),
              ),
            ],
          ),
        ],
      );
      addTearDown(testRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reminderFrequencyProvider.overrideWith(
              (ref) async => ReminderFrequency.monthly,
            ),
            reminderTimeOfDayProvider.overrideWith(
              (ref) async => ReminderTimeOfDay.morning,
            ),
            themeModeProvider.overrideWith((ref) async => ThemeMode.system),
            appVersionProvider.overrideWith((ref) async => '0.1.0'),
            lastBackupAtProvider.overrideWith((ref) async => null),
          ],
          child: MaterialApp.router(routerConfig: testRouter),
        ),
      );
      await tester.pumpAndSettle();

      final dadosHeader = find.text('Dados');
      final backupTile = find.text('Backup e restauração');
      await tester.scrollUntilVisible(
        dadosHeader,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(dadosHeader, findsOneWidget);
      expect(backupTile, findsOneWidget);

      await tester.tap(backupTile);
      await tester.pumpAndSettle();

      expect(find.byType(BackupRestoreScreen), findsOneWidget);
      expect(find.text('Nenhum backup realizado'), findsOneWidget);
      expect(find.text('Criar backup'), findsOneWidget);
      expect(find.text('Restaurar backup'), findsOneWidget);
    },
  );

  test('app router registers /settings/backup route', () {
    final router = createRouter(initialLocation: '/expenses');
    addTearDown(router.dispose);
    final matches = router.configuration.findMatch(Uri.parse('/settings/backup'));
    expect(matches.matches, isNotEmpty);
    expect(matches.fullPath, '/settings/backup');
  });
}
