import 'package:deduzai/core/diagnostics/diagnostic_sanitizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DiagnosticSanitizer.sanitize', () {
    test('redacts formatted and unformatted CPFs', () {
      const input = 'Erro ao salvar CPF 123.456.789-00 e raw 98765432100';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(sanitized, 'Erro ao salvar CPF [CPF] e raw [CPF]');
    });

    test('redacts formatted and unformatted CNPJs before CPFs', () {
      const input =
          'Falha BrasilAPI para 12.345.678/0001-90 e raw 11222333000181';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(sanitized, 'Falha BrasilAPI para [CNPJ] e raw [CNPJ]');
    });

    test('redacts BRL monetary amounts', () {
      const input =
          r'Valor R$ 1.250,00 divergente de R$95,50 e r$ 12.345.678,99';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(sanitized, 'Valor [VALOR] divergente de [VALOR] e [VALOR]');
    });

    test('redacts email addresses', () {
      const input = 'Contato usuario.teste+ir@dominio.com.br falhou';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(sanitized, 'Contato [EMAIL] falhou');
    });

    test('redacts local document and receipt filesystem paths', () {
      const input =
          'FileSystemException: Cannot open file, '
          "path = '/var/mobile/Containers/Data/Application/ABC/Documents/receipts/nota_2026.pdf' "
          'and /data/user/0/br.com.skillo.deduzai/app_flutter/receipts/img.jpg '
          'and receipts/comprovante_1.png';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(sanitized, isNot(contains('nota_2026.pdf')));
      expect(sanitized, isNot(contains('img.jpg')));
      expect(sanitized, isNot(contains('comprovante_1.png')));
      expect(sanitized, isNot(contains('/var/mobile')));
      expect(sanitized, isNot(contains('/data/user')));
      expect(sanitized, contains('[PATH]'));
    });

    test('preserves Dart package stack frames and line numbers', () {
      const stack =
          '#0      ExpenseRepository.save '
          '(package:deduzai/features/expenses/data/expense_repository.dart:142:7)\n'
          '#1      _rootRunUnary (dart:async/zone.dart:1407:47)';

      final sanitized = DiagnosticSanitizer.sanitize(stack);

      expect(sanitized, stack);
    });

    test('redacts mixed PII tokens in a single exception message', () {
      const input =
          'Erro CPF 123.456.789-00 CNPJ 12.345.678/0001-90 '
          r'R$ 1.250,00 arquivo /Users/joao/Documents/receipts/recibo.pdf '
          'email joao@exemplo.com';

      final sanitized = DiagnosticSanitizer.sanitize(input);

      expect(
        sanitized,
        'Erro CPF [CPF] CNPJ [CNPJ] [VALOR] arquivo [PATH] email [EMAIL]',
      );
    });
  });

  group('DiagnosticSanitizer.sanitizeStackTrace', () {
    test('truncates long stack traces and sanitizes sensitive lines', () {
      final rawLines = List<String>.generate(
        25,
        (i) =>
            '#$i      fn$i '
            '(package:deduzai/core/sample.dart:${i + 10}:5) CPF 123.456.789-00',
      );
      final trace = StackTrace.fromString(rawLines.join('\n'));

      final sanitized = DiagnosticSanitizer.sanitizeStackTrace(
        trace,
        maxLines: 5,
      );

      final lines = sanitized.split('\n');
      expect(lines.length, 6);
      expect(lines.first, contains('package:deduzai/core/sample.dart:10:5'));
      expect(lines.first, contains('[CPF]'));
      expect(lines.first, isNot(contains('123.456.789-00')));
      expect(lines.last, '... (20 linhas omitidas)');
    });
  });
}
