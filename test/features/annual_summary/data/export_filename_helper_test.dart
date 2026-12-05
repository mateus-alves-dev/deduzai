import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/data/export_filename_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2025, 3, 14);

  Expense expense({
    String category = 'saude',
    String? beneficiary,
    String description = 'Mensalidade Escola',
  }) => Expense(
    id: 'e1',
    date: date,
    category: category,
    amountInCents: 1000,
    description: description,
    beneficiario: beneficiary,
    origem: 'MANUAL',
    createdAt: date,
  );

  test('maps all categories to stable directory names', () {
    expect(DeductionCategory.values.map(ExportFilenameHelper.categorySlug), [
      'saude',
      'educacao',
      'pensao_alimenticia',
      'previdencia_privada',
      'dependentes',
      'previdencia_social',
      'doacoes_incentivadas',
      'livro_caixa',
    ]);
  });

  test('normalizes accents, punctuation and extension', () {
    expect(
      ExportFilenameHelper().nextReceiptPath(
        expense(beneficiary: 'Clínica São José — Exames!'),
        localPath: '/synthetic/receipt.JPG',
      ),
      'comprovantes/saude/2025-03-14_clinica_sao_jose_exames.jpg',
    );
    expect(ExportFilenameHelper.sanitizeLabel('Joa\u0303o'), 'joao');
    expect(ExportFilenameHelper.sanitizeLabel('a' * 45), 'a' * 40);
  });

  test('falls back to description and safe defaults', () {
    final helper = ExportFilenameHelper();
    expect(
      helper.nextReceiptPath(
        expense(category: 'educacao', beneficiary: '  '),
        localPath: '/synthetic/no-extension',
      ),
      'comprovantes/educacao/2025-03-14_mensalidade_escola.jpg',
    );
    expect(
      helper.nextReceiptPath(
        expense(description: ' / .. '),
        localPath: '/synthetic/receipt.!',
      ),
      'comprovantes/saude/2025-03-14_despesa.jpg',
    );
  });

  test('disambiguates colliding names across receipts and extensions', () {
    final helper = ExportFilenameHelper();
    final first = helper.nextReceiptPath(
      expense(beneficiary: 'Clínica'),
      localPath: '/synthetic/first.jpg',
    );
    final second = helper.nextReceiptPath(
      expense(beneficiary: 'Clinica'),
      localPath: '/synthetic/pdf-receipt',
      mimeType: 'application/pdf',
    );
    final third = helper.nextReceiptPath(
      expense(beneficiary: 'Clínica'),
      localPath: '/synthetic/another.jpg',
    );
    expect(first, 'comprovantes/saude/2025-03-14_clinica.jpg');
    expect(second, 'comprovantes/saude/2025-03-14_clinica_2.pdf');
    expect(third, 'comprovantes/saude/2025-03-14_clinica_3.jpg');
  });

  test('formats an 11-digit CPF and rejects malformed values', () {
    expect(ExportFilenameHelper.formatCpf('12345678901'), '123.456.789-01');
    expect(ExportFilenameHelper.formatCpf('123.456.789-01'), '123.456.789-01');
    for (final value in [null, '', '12345', '123456789012', 'A12345678901']) {
      expect(ExportFilenameHelper.formatCpf(value), isNull);
    }
  });
}
