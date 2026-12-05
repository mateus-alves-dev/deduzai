import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/annual_summary/data/search_filter_summary_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const format = SearchFilterSummaryFormatter.format;

  test('labels the unfiltered scope', () {
    expect(format(const SearchFilter()), ['Todos os gastos (sem filtros)']);
  });

  test('lists every active criterion including closed ranges', () {
    expect(
      format(
        SearchFilter(
          query: 'clínica',
          categories: [DeductionCategory.saude, DeductionCategory.educacao],
          dateFrom: DateTime(2025),
          dateTo: DateTime(2025, 12, 31),
          amountMinCents: 5000,
          amountMaxCents: 50000,
          receiptFilter: SearchReceiptFilter.withReceipt,
          sortOrder: SearchSortOrder.amountDesc,
        ),
      ),
      [
        'Busca: "clínica"',
        'Categorias: Saúde, Educação',
        'Período: 01/01/2025 a 31/12/2025',
        r'Valor: R$ 50,00 a R$ 500,00',
        'Comprovante: Com comprovante',
        'Ordenação: Valor (maior)',
      ],
    );
  });

  test('supports lower bounds, zero amounts and the default sort', () {
    expect(
      format(SearchFilter(dateFrom: DateTime(2025), amountMinCents: 0)),
      [
        'Período: a partir de 01/01/2025',
        r'Valor: a partir de R$ 0,00',
        'Ordenação: Data (mais recente)',
      ],
    );
  });

  test('supports upper bounds and filtering by absent receipts', () {
    expect(
      format(
        SearchFilter(
          dateTo: DateTime(2025, 12, 31),
          amountMaxCents: 50000,
          receiptFilter: SearchReceiptFilter.withoutReceipt,
        ),
      ),
      [
        'Período: até 31/12/2025',
        r'Valor: até R$ 500,00',
        'Comprovante: Sem comprovante',
        'Ordenação: Data (mais recente)',
      ],
    );
  });

  test('labels each alternative sort even when it is the only criterion', () {
    for (final (sort, label) in [
      (SearchSortOrder.dateAsc, 'Data (mais antigo)'),
      (SearchSortOrder.amountDesc, 'Valor (maior)'),
      (SearchSortOrder.amountAsc, 'Valor (menor)'),
      (SearchSortOrder.categoryAz, 'Categoria (A–Z)'),
    ]) {
      expect(format(SearchFilter(sortOrder: sort)), ['Ordenação: $label']);
    }
  });
}
