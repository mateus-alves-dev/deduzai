import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deduzai/core/diagnostics/diagnostic_sanitizer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// A single sanitized error record stored locally in `diagnostics.log`.
class DiagnosticLogEntry {
  const DiagnosticLogEntry({
    required this.timestampUtc,
    required this.source,
    required this.errorType,
    required this.message,
    this.stackTrace = '',
  });

  factory DiagnosticLogEntry.fromJson(Map<String, dynamic> json) {
    return DiagnosticLogEntry(
      timestampUtc: json['timestampUtc'] as String? ?? '',
      source: json['source'] as String? ?? 'runtime',
      errorType: json['errorType'] as String? ?? 'Object',
      message: json['message'] as String? ?? '',
      stackTrace: json['stackTrace'] as String? ?? '',
    );
  }

  final String timestampUtc;
  final String source;
  final String errorType;
  final String message;
  final String stackTrace;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'timestampUtc': timestampUtc,
    'source': source,
    'errorType': errorType,
    'message': message,
    'stackTrace': stackTrace,
  };
}

/// Callback returning the app's semantic version and build number.
typedef AppVersionLoader = Future<({String version, String buildNumber})>
    Function();

/// Zero-telemetry local diagnostic log service backed by a bounded ring-buffer
/// file (`diagnostics.log`) inside the application support directory.
class DiagnosticLogService {
  DiagnosticLogService({
    Future<Directory> Function()? supportDirectoryProvider,
    Future<Directory> Function()? temporaryDirectoryProvider,
    AppVersionLoader? appVersionLoader,
    DateTime Function()? now,
    String Function()? platformName,
    String Function()? osVersion,
    this.maxEntries = defaultMaxEntries,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory,
       _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory,
       _appVersionLoader = appVersionLoader ?? _defaultAppVersionLoader,
       _now = now ?? DateTime.now,
       _platformName = platformName ?? (() => Platform.operatingSystem),
       _osVersion = osVersion ?? (() => Platform.operatingSystemVersion);

  /// Maximum number of recent error entries retained on disk.
  static const int defaultMaxEntries = 50;

  /// Filename used inside the application support directory.
  static const String logFileName = 'diagnostics.log';

  /// Fixed filename used when exporting a report to the temporary directory.
  static const String exportFileName = 'deduzai-diagnostico.txt';

  final Future<Directory> Function() _supportDirectoryProvider;
  final Future<Directory> Function() _temporaryDirectoryProvider;
  final AppVersionLoader _appVersionLoader;
  final DateTime Function() _now;
  final String Function() _platformName;
  final String Function() _osVersion;

  /// Maximum entries kept in the rolling buffer.
  final int maxEntries;

  Future<void> _writeQueue = Future<void>.value();

  static Future<({String version, String buildNumber})>
  _defaultAppVersionLoader() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return (version: info.version, buildNumber: info.buildNumber);
    } on Object {
      return (version: 'desconhecida', buildNumber: '0');
    }
  }

  Future<File> _logFile() async {
    final dir = await _supportDirectoryProvider();
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return File(p.join(dir.path, logFileName));
  }

  /// Records an uncaught error into the bounded local log.
  ///
  /// Never throws so error logging cannot trigger a recursive failure loop.
  Future<void> recordError({
    required Object error,
    StackTrace? stackTrace,
    String source = 'runtime',
  }) {
    final entry = DiagnosticLogEntry(
      timestampUtc: _now().toUtc().toIso8601String(),
      source: DiagnosticSanitizer.sanitize(source),
      errorType: DiagnosticSanitizer.sanitize(error.runtimeType.toString()),
      message: DiagnosticSanitizer.sanitize(error.toString()),
      stackTrace: DiagnosticSanitizer.sanitizeStackTrace(stackTrace),
    );

    return _writeQueue = _writeQueue
        .then((_) => _appendEntry(entry))
        .catchError((Object _) {});
  }

  Future<void> _appendEntry(DiagnosticLogEntry entry) async {
    try {
      final file = await _logFile();
      final existing = await _readEntriesFromFile(file);
      final updated = <DiagnosticLogEntry>[...existing, entry];
      final bounded = updated.length > maxEntries
          ? updated.sublist(updated.length - maxEntries)
          : updated;
      final content = bounded
          .map((item) => jsonEncode(item.toJson()))
          .join('\n');
      await file.writeAsString('$content\n', flush: true);
    } on Object {
      // Swallow silently to avoid recursive error handling loops.
    }
  }

  /// Returns all persisted diagnostic entries currently in the rolling buffer.
  Future<List<DiagnosticLogEntry>> readEntries() async {
    await _writeQueue;
    try {
      final file = await _logFile();
      return _readEntriesFromFile(file);
    } on Object {
      return const <DiagnosticLogEntry>[];
    }
  }

  Future<List<DiagnosticLogEntry>> _readEntriesFromFile(File file) async {
    if (!file.existsSync()) return const <DiagnosticLogEntry>[];

    final lines = await file.readAsLines();
    final entries = <DiagnosticLogEntry>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          entries.add(DiagnosticLogEntry.fromJson(decoded));
        }
      } on Object {
        // Ignore corrupted or partial lines.
      }
    }
    return entries;
  }

  /// Builds a sanitized UTF-8 diagnostic report suitable for sharing.
  Future<String> buildSanitizedReport() async {
    final entries = await readEntries();
    final appInfo = await _appVersionLoader();
    final platform = DiagnosticSanitizer.sanitize(_platformName());
    final os = DiagnosticSanitizer.sanitize(_osVersion());
    final generatedAt = _now().toUtc().toIso8601String();

    final buffer = StringBuffer()
      ..writeln('DeduzAí — Relatório de Diagnóstico')
      ..writeln('Gerado em: $generatedAt')
      ..writeln('Versão do app: ${appInfo.version}+${appInfo.buildNumber}')
      ..writeln('Plataforma: $platform')
      ..writeln('Sistema operacional: $os')
      ..writeln('---');

    if (entries.isEmpty) {
      buffer.writeln('Nenhum erro registrado.');
      return buffer.toString();
    }

    buffer.writeln('Registros (${entries.length}):');
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final source = DiagnosticSanitizer.sanitize(entry.source);
      final errorType = DiagnosticSanitizer.sanitize(entry.errorType);
      final message = DiagnosticSanitizer.sanitize(entry.message);
      final stack = DiagnosticSanitizer.sanitize(entry.stackTrace);

      buffer
        ..writeln()
        ..writeln('[#${i + 1}] ${entry.timestampUtc} ($source) $errorType')
        ..writeln('Mensagem: $message');
      if (stack.isNotEmpty) {
        buffer
          ..writeln('Stack:')
          ..writeln(stack);
      }
    }

    return buffer.toString();
  }

  /// Writes the sanitized report to `<tempDir>/deduzai-diagnostico.txt`.
  Future<File> writeReportFile() async {
    final report = await buildSanitizedReport();
    final tempDir = await _temporaryDirectoryProvider();
    if (!tempDir.existsSync()) {
      await tempDir.create(recursive: true);
    }
    final file = File(p.join(tempDir.path, exportFileName));
    await file.writeAsString(report, flush: true);
    return file;
  }

  /// Clears all locally persisted diagnostic logs.
  Future<void> clear() async {
    await _writeQueue;
    try {
      final file = await _logFile();
      if (file.existsSync()) {
        await file.delete();
      }
    } on Object {
      // Ignore deletion errors.
    }
  }
}

/// Riverpod provider exposing the app's [DiagnosticLogService].
final diagnosticLogServiceProvider = Provider<DiagnosticLogService>(
  (ref) => DiagnosticLogService(),
);

/// Callback that opens the native share sheet for a diagnostic `.txt` file.
typedef DiagnosticFileSharer = Future<void> Function({
  required String filePath,
  required String subject,
});

/// Riverpod provider for sharing exported diagnostic reports via [SharePlus].
final diagnosticFileSharerProvider = Provider<DiagnosticFileSharer>(
  (ref) =>
      ({required filePath, required subject}) async {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(filePath, mimeType: 'text/plain')],
            subject: subject,
          ),
        );
      },
);
