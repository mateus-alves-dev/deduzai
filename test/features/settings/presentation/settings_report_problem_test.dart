import 'dart:io';

import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/diagnostics/diagnostic_log_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDiagnosticLogService extends Mock implements DiagnosticLogService {}

void main() {
  late _MockDiagnosticLogService mockDiagnostics;

  setUp(() {
    mockDiagnostics = _MockDiagnosticLogService();
    when(() => mockDiagnostics.writeReportFile()).thenAnswer(
      (_) async => File('/tmp/deduzai-diagnostico.txt'),
    );
  });

  Future<void> pumpSettings(
    WidgetTester tester, {
    required DiagnosticFileSharer sharer,
  }) async {
    final container = ProviderContainer(
      overrides: [
        diagnosticLogServiceProvider.overrideWithValue(mockDiagnostics),
        diagnosticFileSharerProvider.overrideWithValue(sharer),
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

  Future<void> scrollToReportTile(WidgetTester tester) async {
    final tile = find.text('Reportar problema');
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shows support email and privacy notice, then shares diagnostic file',
    (tester) async {
      String? sharedPath;
      String? sharedSubject;

      await pumpSettings(
        tester,
        sharer: ({required filePath, required subject}) async {
          sharedPath = filePath;
          sharedSubject = subject;
        },
      );

      await scrollToReportTile(tester);
      await tester.tap(find.text('Reportar problema'));
      await tester.pumpAndSettle();

      expect(find.textContaining(AppLegalConfig.supportEmail), findsOneWidget);
      expect(
        find.textContaining('Nenhum dado pessoal ou fiscal'),
        findsOneWidget,
      );
      expect(find.text('Compartilhar diagnóstico'), findsOneWidget);

      await tester.tap(find.text('Compartilhar diagnóstico'));
      await tester.pumpAndSettle();

      verify(() => mockDiagnostics.writeReportFile()).called(1);
      expect(sharedPath, '/tmp/deduzai-diagnostico.txt');
      expect(sharedSubject, 'Diagnóstico DeduzAí');
    },
  );

  testWidgets('cancelling dialog does not generate or share report', (
    tester,
  ) async {
    var shareCalled = false;

    await pumpSettings(
      tester,
      sharer: ({required filePath, required subject}) async {
        shareCalled = true;
      },
    );

    await scrollToReportTile(tester);
    await tester.tap(find.text('Reportar problema'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => mockDiagnostics.writeReportFile());
    expect(shareCalled, isFalse);
  });
}
