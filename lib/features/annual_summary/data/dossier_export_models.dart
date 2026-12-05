import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/features/annual_summary/data/export_filename_helper.dart';

class MissingReceiptEntry {
  const MissingReceiptEntry({required this.expenseId, required this.localPath});

  final String expenseId;
  final String localPath;

  Map<String, String> toJson() => {
    'expenseId': expenseId,
    'localPath': localPath,
  };
}

class DossierManifest {
  const DossierManifest({
    required this.summary,
    required this.generatedAt,
    required this.expenses,
    required this.archivedPathsByExpenseId,
    required this.missingReceipts,
  });

  final AnnualSummary summary;
  final DateTime generatedAt;
  final List<Expense> expenses;
  final Map<String, List<String>> archivedPathsByExpenseId;
  final List<MissingReceiptEntry> missingReceipts;

  int get receiptCount =>
      archivedPathsByExpenseId.values.fold(0, (total, paths) {
        return total + paths.length;
      });

  Map<String, Object> toJson() => {
    'fiscalYear': summary.fiscalYear,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'expenseCount': expenses.length,
    'totalInCents': summary.totalInCents,
    'totalDeductibleInCents': summary.totalDeductibleInCents,
    'dependentCount': summary.dependentCount,
    'dependentDeductionInCents': summary.dependentDeductionInCents,
    'receiptCount': receiptCount,
    'expenses': [
      for (final expense in expenses)
        {
          'expenseId': expense.id,
          'date': ExportFilenameHelper.isoDate(expense.date),
          'category': ExportFilenameHelper.categorySlug(
            ExportFilenameHelper.categoryOf(expense),
          ),
          'description': expense.description,
          'amountInCents': expense.amountInCents,
          'receiptPaths': archivedPathsByExpenseId[expense.id] ?? <String>[],
        },
    ],
    'missingReceipts': [for (final entry in missingReceipts) entry.toJson()],
  };
}

class DossierResult {
  const DossierResult({
    required this.zipFile,
    required this.receiptCount,
    required this.missingReceipts,
  });

  final File zipFile;
  final int receiptCount;
  final List<MissingReceiptEntry> missingReceipts;
}
