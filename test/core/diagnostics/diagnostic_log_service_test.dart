import 'dart:io';

import 'package:deduzai/core/diagnostics/diagnostic_log_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempRoot;
  late Directory supportDir;
  late Directory exportDir;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('deduzai_diag_test_');
    supportDir = Directory('${tempRoot.path}/support');
    exportDir = Directory('${tempRoot.path}/export');
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  DiagnosticLogService createService({
    int maxEntries = DiagnosticLogService.defaultMaxEntries,
    Future<Directory> Function()? supportDirectoryProvider,
  }) {
    return DiagnosticLogService(
      supportDirectoryProvider:
          supportDirectoryProvider ?? () async => supportDir,
      temporaryDirectoryProvider: () async => exportDir,
      appVersionLoader: () async => (version: '1.0.0', buildNumber: '1'),
      now: () => DateTime.utc(2026, 12, 5, 14, 30),
      platformName: () => 'ios',
      osVersion: () => 'Version 18.0 (Build 22A3354)',
      maxEntries: maxEntries,
    );
  }

  group('DiagnosticLogService', () {
    test('persists sanitized entries across service instances', () async {
      final writer = createService();
      await writer.recordError(
        error: Exception(
          'Falha CPF 123.456.789-00 CNPJ 12.345.678/0001-90 '
          r'R$ 350,00 /Users/maria/Documents/receipts/nota.pdf',
        ),
        stackTrace: StackTrace.fromString(
          '#0      foo (package:deduzai/app/app.dart:12:3)',
        ),
        source: 'flutter_error',
      );

      final reader = createService();
      final entries = await reader.readEntries();

      expect(entries, hasLength(1));
      expect(entries.first.source, 'flutter_error');
      expect(entries.first.message, isNot(contains('123.456.789-00')));
      expect(entries.first.message, isNot(contains('12.345.678/0001-90')));
      expect(entries.first.message, isNot(contains('350,00')));
      expect(entries.first.message, isNot(contains('nota.pdf')));
      expect(entries.first.message, contains('[CPF]'));
      expect(entries.first.message, contains('[CNPJ]'));
      expect(entries.first.message, contains('[VALOR]'));
      expect(entries.first.message, contains('[PATH]'));
      expect(
        entries.first.stackTrace,
        contains('package:deduzai/app/app.dart:12:3'),
      );
    });

    test('truncates rolling buffer to maxEntries (ring-buffer)', () async {
      final service = createService(maxEntries: 3);

      for (var i = 1; i <= 5; i++) {
        await service.recordError(error: StateError('erro-$i'));
      }

      final entries = await service.readEntries();
      expect(entries, hasLength(3));
      expect(entries[0].message, contains('erro-3'));
      expect(entries[1].message, contains('erro-4'));
      expect(entries[2].message, contains('erro-5'));
    });

    test('swallows storage errors silently during recordError', () async {
      final broken = createService(
        supportDirectoryProvider: () async =>
            throw const FileSystemException('disk full'),
      );

      await expectLater(
        broken.recordError(error: StateError('boom')),
        completes,
      );
    });

    test('formats report with fallback message when no errors exist', () async {
      final service = createService();

      final report = await service.buildSanitizedReport();

      expect(report, contains('DeduzAí — Relatório de Diagnóstico'));
      expect(report, contains('Versão do app: 1.0.0+1'));
      expect(report, contains('Plataforma: ios'));
      expect(report, contains('Sistema operacional: Version 18.0'));
      expect(report, contains('Nenhum erro registrado.'));
    });

    test('writes deduzai-diagnostico.txt to temporary directory', () async {
      final service = createService();
      await service.recordError(
        error: ArgumentError('bad input 123.456.789-00'),
        source: 'platform_dispatcher',
      );

      final file = await service.writeReportFile();

      expect(file.existsSync(), isTrue);
      expect(file.path, endsWith('deduzai-diagnostico.txt'));
      final content = await file.readAsString();
      expect(content, contains('Versão do app: 1.0.0+1'));
      expect(content, contains('platform_dispatcher'));
      expect(content, contains('[CPF]'));
      expect(content, isNot(contains('123.456.789-00')));
    });
  });
}
