import 'dart:io';

import 'package:deduzai/app/bootstrap.dart';
import 'package:deduzai/core/diagnostics/diagnostic_log_service.dart';
import 'package:deduzai/core/widgets/release_error_fallback_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('deduzai_bootstrap_err_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ReleaseErrorFallbackWidget', () {
    testWidgets(
      'renders calm Brazilian Portuguese copy without exposing raw exceptions',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: ReleaseErrorFallbackWidget()),
          ),
        );

        expect(
          find.text('Algo deu errado ao exibir esta seção.'),
          findsOneWidget,
        );
        expect(find.textContaining('Configurações'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'configureGlobalErrorHandlers uses ReleaseErrorFallbackWidget in release',
      (tester) async {
        final previousOnError = FlutterError.onError;
        final previousPlatformOnError = PlatformDispatcher.instance.onError;
        final previousBuilder = ErrorWidget.builder;

        late Widget builtWidget;
        try {
          final diagnostics = DiagnosticLogService(
            supportDirectoryProvider: () async => tempDir,
          );
          configureGlobalErrorHandlers(diagnostics, isReleaseMode: true);

          builtWidget = ErrorWidget.builder(
            FlutterErrorDetails(
              exception: StateError('secret CPF 123.456.789-00'),
            ),
          );
        } finally {
          FlutterError.onError = previousOnError;
          PlatformDispatcher.instance.onError = previousPlatformOnError;
          ErrorWidget.builder = previousBuilder;
        }

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: builtWidget)),
        );

        expect(find.byType(ReleaseErrorFallbackWidget), findsOneWidget);
        expect(
          find.text('Algo deu errado ao exibir esta seção.'),
          findsOneWidget,
        );
        expect(find.textContaining('123.456.789-00'), findsNothing);
        expect(find.textContaining('StateError'), findsNothing);
      },
    );
  });
}
