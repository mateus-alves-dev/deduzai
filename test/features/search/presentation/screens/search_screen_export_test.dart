import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_button.dart';
import 'package:deduzai/features/expense_list/presentation/providers/expense_list_provider.dart';
import 'package:deduzai/features/search/presentation/providers/search_providers.dart';
import 'package:deduzai/features/search/presentation/screens/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _filter = SearchFilter(
  categories: [DeductionCategory.educacao],
  sortOrder: SearchSortOrder.amountDesc,
);

class _EducationSearch extends SearchNotifier {
  @override
  SearchFilter build() => _filter;
}

class _SearchExport extends ExportService {
  final result = Completer<File>();
  SearchFilter? filter;
  List<Expense>? expenses;

  @override
  Future<File> generateSearchPdf(SearchFilter filter, List<Expense> expenses) {
    this.filter = filter;
    this.expenses = expenses;
    return result.future;
  }
}

void main() {
  final results = [
    for (final (id, month, amount) in [
      ('curso-a', 1, 20000),
      ('curso-b', 5, 10000),
    ])
      Expense(
        id: id,
        date: DateTime(2025, month),
        category: 'educacao',
        amountInCents: amount,
        description: id,
        origem: 'MANUAL',
        createdAt: DateTime(2025, month),
      ),
  ];
  final exportButton = find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == 'Exportar resultado',
  );

  Widget app(Future<List<Expense>> resultsFuture, {ExportService? service}) =>
      ProviderScope(
        overrides: [
          searchNotifierProvider.overrideWith(_EducationSearch.new),
          searchResultsProvider.overrideWith((_) => resultsFuture),
          filterFavoritesProvider.overrideWith((_) => Stream.value([])),
          for (final expense in results)
            expenseHasReceiptProvider(expense.id).overrideWithValue(
              const AsyncData(false),
            ),
          if (service != null) exportServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SearchScreen()),
      );

  testWidgets('disables export for an empty result', (tester) async {
    await tester.pumpWidget(app(Future.value([])));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum gasto encontrado.'), findsOneWidget);
    expect(tester.widget<IconButton>(exportButton).onPressed, isNull);
  });

  testWidgets('exports the current results in order with their active filter', (
    tester,
  ) async {
    final pendingResults = Completer<List<Expense>>();
    final service = _SearchExport();
    await tester.pumpWidget(app(pendingResults.future, service: service));
    expect(tester.widget<IconButton>(exportButton).onPressed, isNull);

    pendingResults.complete(results);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(exportButton).onPressed, isNotNull);
    await tester.tap(exportButton);
    await tester.pumpAndSettle();
    expect(find.text('Planilha CSV'), findsOneWidget);
    expect(find.text('Relatório PDF'), findsOneWidget);
    await tester.tap(find.text('Relatório PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(service.filter, _filter);
    expect(service.expenses, orderedEquals(results));
    expect(find.byType(ExportProgressIcon), findsOneWidget);
    expect(tester.widget<IconButton>(exportButton).onPressed, isNull);

    service.result.completeError(StateError('synthetic failure'));
    await tester.pumpAndSettle();
    expect(find.text('Erro ao exportar. Tente novamente.'), findsOneWidget);
    expect(find.byType(ExportProgressIcon), findsNothing);
    expect(tester.widget<IconButton>(exportButton).onPressed, isNotNull);
  });
}
