import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:intl/intl.dart';

class SearchFilterSummaryFormatter {
  static final _date = DateFormat('dd/MM/yyyy');
  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  static List<String> format(SearchFilter filter) {
    if (!filter.hasActiveFilters) return ['Todos os gastos (sem filtros)'];

    final period = _range(filter.dateFrom, filter.dateTo, _date.format);
    final amount = _range(
      filter.amountMinCents,
      filter.amountMaxCents,
      (cents) => _currency.format(cents / 100).replaceAll('\u00A0', ' '),
    );
    return [
      if (filter.query.isNotEmpty) 'Busca: "${filter.query}"',
      if (filter.categories.isNotEmpty)
        'Categorias: ${filter.categories.map((c) => c.label).join(', ')}',
      if (period != null) 'Período: $period',
      if (amount != null) 'Valor: $amount',
      if (filter.receiptFilter == SearchReceiptFilter.withReceipt)
        'Comprovante: Com comprovante',
      if (filter.receiptFilter == SearchReceiptFilter.withoutReceipt)
        'Comprovante: Sem comprovante',
      'Ordenação: ${sortLabel(filter.sortOrder)}',
    ];
  }

  static String sortLabel(SearchSortOrder order) => switch (order) {
    SearchSortOrder.dateDesc => 'Data (mais recente)',
    SearchSortOrder.dateAsc => 'Data (mais antigo)',
    SearchSortOrder.amountDesc => 'Valor (maior)',
    SearchSortOrder.amountAsc => 'Valor (menor)',
    SearchSortOrder.categoryAz => 'Categoria (A–Z)',
  };

  static String? _range<T>(T? from, T? to, String Function(T) format) {
    if (from != null && to != null) return '${format(from)} a ${format(to)}';
    if (from != null) return 'a partir de ${format(from)}';
    if (to != null) return 'até ${format(to)}';
    return null;
  }
}
