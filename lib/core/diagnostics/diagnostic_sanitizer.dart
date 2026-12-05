/// Pure functions that redact sensitive personal, fiscal, and device-path
/// information from diagnostic messages and stack traces before local storage
/// or user-initiated export.
abstract final class DiagnosticSanitizer {
  /// Default maximum number of stack trace lines retained per entry.
  static const int defaultMaxStackLines = 20;

  static final RegExp _filePathPattern = RegExp(
    '(?:file://)?(?:'
    '(?:/var/mobile|/Users|/data/(?:user|data)|/storage/emulated)'
    r'''[^\s"'<>()]+|'''
    r'''[^\s"'<>()]*(?:/Documents/|/receipts/|/app_flutter/|/Application\ Support/)[^\s"'<>()]*|'''
    r'''\breceipts/[^\s"'<>()]+)''',
  );

  static final RegExp _emailPattern = RegExp(
    r'\b[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}\b',
  );

  static final RegExp _brlAmountPattern = RegExp(
    r'R\$\s*-?(?:\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _formattedCnpjPattern = RegExp(
    r'\b\d{2}\.\d{3}\.\d{3}/\d{4}-\d{2}\b',
  );

  static final RegExp _unformattedCnpjPattern = RegExp(
    r'(?<!\d)\d{14}(?!\d)',
  );

  static final RegExp _formattedCpfPattern = RegExp(
    r'\b\d{3}\.\d{3}\.\d{3}-\d{2}\b',
  );

  static final RegExp _unformattedCpfPattern = RegExp(
    r'(?<!\d)\d{11}(?!\d)',
  );

  /// Redacts local document/receipt paths, emails, BRL monetary values, CNPJs,
  /// and CPFs from [input], preserving Dart package stack frames and line
  /// numbers.
  static String sanitize(String input) {
    if (input.isEmpty) return input;

    var result = input;
    result = result.replaceAll(_filePathPattern, '[PATH]');
    result = result.replaceAll(_emailPattern, '[EMAIL]');
    result = result.replaceAll(_brlAmountPattern, '[VALOR]');
    result = result.replaceAll(_formattedCnpjPattern, '[CNPJ]');
    result = result.replaceAll(_unformattedCnpjPattern, '[CNPJ]');
    result = result.replaceAll(_formattedCpfPattern, '[CPF]');
    result = result.replaceAll(_unformattedCpfPattern, '[CPF]');
    return result;
  }

  /// Sanitizes and truncates [stackTrace] to at most [maxLines] non-empty
  /// lines.
  static String sanitizeStackTrace(
    StackTrace? stackTrace, {
    int maxLines = defaultMaxStackLines,
  }) {
    if (stackTrace == null || maxLines <= 0) return '';

    final lines = stackTrace
        .toString()
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';

    final truncated = lines.length > maxLines;
    final visible = lines.take(maxLines).map(sanitize).toList();
    if (truncated) {
      visible.add('... (${lines.length - maxLines} linhas omitidas)');
    }
    return visible.join('\n');
  }
}
