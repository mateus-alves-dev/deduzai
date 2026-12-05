import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/search/presentation/providers/search_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchNotifier.applyFilter', () {
    test('applies fiscal-year withoutReceipt preset immediately', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final preset = SearchFilter(
        dateFrom: DateTime(2025),
        dateTo: DateTime(2025, 12, 31, 23, 59, 59),
        receiptFilter: SearchReceiptFilter.withoutReceipt,
      );

      container.read(searchNotifierProvider.notifier).applyFilter(preset);

      final state = container.read(searchNotifierProvider);
      expect(state, preset);
      expect(state.dateFrom, DateTime(2025));
      expect(state.dateTo, DateTime(2025, 12, 31, 23, 59, 59));
      expect(state.receiptFilter, SearchReceiptFilter.withoutReceipt);
      expect(state.hasActiveFilters, isTrue);
    });

    test('cancels pending setQuery debounce timer before applying preset',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(searchNotifierProvider.notifier)
        ..setQuery('stale-query');

      final preset = SearchFilter(
        dateFrom: DateTime(2025),
        dateTo: DateTime(2025, 12, 31, 23, 59, 59),
        receiptFilter: SearchReceiptFilter.withoutReceipt,
      );

      notifier.applyFilter(preset);

      // Wait longer than the 300ms debounce window.
      await Future<void>.delayed(const Duration(milliseconds: 400));

      final state = container.read(searchNotifierProvider);
      expect(state, preset);
      expect(state.query, isEmpty);
    });
  });
}
