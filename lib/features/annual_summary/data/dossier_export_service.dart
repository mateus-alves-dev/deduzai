import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/features/annual_summary/data/dossier_export_models.dart';
import 'package:deduzai/features/annual_summary/data/export_filename_helper.dart';
import 'package:deduzai/features/annual_summary/data/export_files.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dossier_export_service.g.dart';

@riverpod
DossierExportService dossierExportService(Ref ref) =>
    DossierExportService(ref.watch(exportServiceProvider));

class DossierExportService {
  const DossierExportService(this._exportService);

  final ExportService _exportService;

  Future<DossierResult> generateDossier(
    AnnualSummary summary,
    List<Expense> expenses, {
    Map<String, Dependent> dependentsById = const {},
    ExportOptions options = const ExportOptions(),
  }) async {
    final now = DateTime.now();
    final receipts = await _exportService.resolveReceipts(expenses);
    final archive = await compute(
      _buildDossier,
      (
        summary: summary,
        expenses: expenses,
        options: options,
        generatedAt: now,
        fonts: await PdfFontBundle.load(),
        dependentsById: dependentsById,
        receiptsByExpenseId: receipts,
      ),
    );
    final timestamp = ExportFilenameHelper.timestamp(now);
    final zip = await writeTemporaryExport(
      'DeduzAi_Dossie_IR_${summary.fiscalYear}_$timestamp.zip',
      archive.bytes,
    );
    return DossierResult(
      zipFile: zip,
      receiptCount: archive.receiptCount,
      missingReceipts: archive.missingReceipts,
    );
  }
}

Future<
  ({
    Uint8List bytes,
    int receiptCount,
    List<MissingReceiptEntry> missingReceipts,
  })
>
_buildDossier(
  ({
    AnnualSummary summary,
    List<Expense> expenses,
    ExportOptions options,
    DateTime generatedAt,
    PdfFontBundle fonts,
    Map<String, Dependent> dependentsById,
    Map<String, List<ExportReceipt>> receiptsByExpenseId,
  })
  request,
) async {
  const export = ExportService();
  final year = request.summary.fiscalYear;
  final expenses = request.expenses.toList()
    ..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate == 0 ? a.id.compareTo(b.id) : byDate;
    });
  final pdf = await export.buildPdfBytes(
    request.summary,
    expenses,
    request.generatedAt,
    request.fonts,
    dependentsById: request.dependentsById,
    receiptsByExpenseId: request.receiptsByExpenseId,
    options: request.options,
  );
  final csv = export.buildCsvContent(
    expenses,
    dependentsById: request.dependentsById,
    expenseIdsWithReceipts: request.receiptsByExpenseId.keys.toSet(),
  );
  final archive = Archive()
    ..addFile(ArchiveFile.bytes('relatorio_IR_$year.pdf', pdf))
    ..addFile(ArchiveFile.bytes('despesas_IR_$year.csv', utf8.encode(csv)));
  final filenames = ExportFilenameHelper();
  final archivedPaths = <String, List<String>>{};
  final missingReceipts = <MissingReceiptEntry>[];

  for (final expense in expenses) {
    final receipts =
        request.receiptsByExpenseId[expense.id] ?? const <ExportReceipt>[];
    for (final receipt in receipts) {
      final Uint8List bytes;
      try {
        bytes = File(receipt.localPath).readAsBytesSync();
      } on FileSystemException {
        missingReceipts.add(
          MissingReceiptEntry(
            expenseId: expense.id,
            localPath: receipt.localPath,
          ),
        );
        continue;
      }
      final path = filenames.nextReceiptPath(
        expense,
        localPath: receipt.localPath,
        mimeType: receipt.mimeType,
      );
      // Most receipts are already compressed images or PDFs.
      archive.addFile(ArchiveFile.noCompress(path, bytes.length, bytes));
      archivedPaths.putIfAbsent(expense.id, () => []).add(path);
    }
  }

  final manifest = DossierManifest(
    summary: request.summary,
    generatedAt: request.generatedAt,
    expenses: expenses,
    archivedPathsByExpenseId: archivedPaths,
    missingReceipts: missingReceipts,
  );
  final json = const JsonEncoder.withIndent('  ').convert(manifest.toJson());
  archive.addFile(ArchiveFile.bytes('manifest.json', utf8.encode(json)));
  return (
    bytes: ZipEncoder().encodeBytes(archive),
    receiptCount: manifest.receiptCount,
    missingReceipts: missingReceipts,
  );
}
