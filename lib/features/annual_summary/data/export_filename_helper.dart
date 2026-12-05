import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/search/domain/search_service.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

/// Assigns unique receipt paths in the order they are added to one dossier.
class ExportFilenameHelper {
  static final Map<String, DeductionCategory> _categoriesByName =
      DeductionCategory.values.asNameMap();
  static final _combiningMarks = RegExp(r'[\u0300-\u036f]');
  static final _separators = RegExp('[^a-z0-9]+');
  static final _edgeUnderscores = RegExp(r'^_+|_+$');
  static final _validExtension = RegExp(r'^[a-z0-9]+$');
  static final _cpfPattern = RegExp(
    r'^(?:[0-9]{11}|[0-9]{3}\.[0-9]{3}\.[0-9]{3}-[0-9]{2})$',
  );
  static final _isoDate = DateFormat('yyyy-MM-dd', 'en_US');
  static final _timestamp = DateFormat('yyyyMMdd_HHmmss', 'en_US');

  final _usedStems = <String>{};

  static DeductionCategory categoryOf(Expense expense) =>
      _categoriesByName[expense.category] ?? DeductionCategory.saude;

  static String categorySlug(DeductionCategory category) => switch (category) {
    DeductionCategory.saude => 'saude',
    DeductionCategory.educacao => 'educacao',
    DeductionCategory.pensaoAlimenticia => 'pensao_alimenticia',
    DeductionCategory.previdenciaPrivada => 'previdencia_privada',
    DeductionCategory.dependentes => 'dependentes',
    DeductionCategory.previdenciaSocial => 'previdencia_social',
    DeductionCategory.doacoesIncentivadas => 'doacoes_incentivadas',
    DeductionCategory.livroCaixa => 'livro_caixa',
  };

  static String expenseLabel(Expense expense) {
    final beneficiary = expense.beneficiario?.trim();
    return beneficiary == null || beneficiary.isEmpty
        ? expense.description
        : beneficiary;
  }

  static String sanitizeLabel(String label) {
    final ascii = SearchService.normalizeText(label)
        .replaceAll(_combiningMarks, '')
        .replaceAll(_separators, '_')
        .replaceAll(_edgeUnderscores, '');
    if (ascii.isEmpty) return 'despesa';
    if (ascii.length <= 40) return ascii;
    return ascii.substring(0, 40).replaceAll(_edgeUnderscores, '');
  }

  static String isoDate(DateTime date) => _isoDate.format(date);

  static String timestamp(DateTime date) => _timestamp.format(date);

  static String receiptExtension(String localPath, {String? mimeType}) {
    if (mimeType?.split(';').first.trim().toLowerCase() == 'application/pdf') {
      return 'pdf';
    }
    final extension = p.extension(localPath).toLowerCase();
    if (extension.isEmpty) return 'jpg';
    final suffix = extension.substring(1);
    return _validExtension.hasMatch(suffix) ? suffix : 'jpg';
  }

  String nextReceiptPath(
    Expense expense, {
    required String localPath,
    String? mimeType,
  }) {
    final category = categorySlug(categoryOf(expense));
    final date = isoDate(expense.date);
    final label = sanitizeLabel(expenseLabel(expense));
    final base = 'comprovantes/$category/${date}_$label';
    final extension = receiptExtension(localPath, mimeType: mimeType);
    var stem = base;
    for (var suffix = 2; !_usedStems.add(stem); suffix++) {
      stem = '${base}_$suffix';
    }
    return '$stem.$extension';
  }

  /// Accepts 11 digits as entered or pasted in the standard CPF format.
  static String? formatCpf(String? value) {
    final cpf = value?.trim();
    if (cpf == null || !_cpfPattern.hasMatch(cpf)) return null;
    final digits = cpf.replaceAll(RegExp('[.-]'), '');
    return '${digits.substring(0, 3)}.${digits.substring(3, 6)}.'
        '${digits.substring(6, 9)}-${digits.substring(9)}';
  }
}
