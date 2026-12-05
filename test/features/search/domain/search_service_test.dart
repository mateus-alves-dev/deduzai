import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/search/domain/search_service.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchService.normalizeText', () {
    test('lowercases and strips Portuguese diacritics across all vowel groups',
        () {
      expect(SearchService.normalizeText('ÀÁÂÃÄ àáâãä'), 'aaaaa aaaaa');
      expect(SearchService.normalizeText('ÈÉÊË èéêë'), 'eeee eeee');
      expect(SearchService.normalizeText('ÌÍÎÏ ìíîï'), 'iiii iiii');
      expect(SearchService.normalizeText('ÒÓÔÕÖ òóôõö'), 'ooooo ooooo');
      expect(SearchService.normalizeText('ÙÚÛÜ ùúûü'), 'uuuu uuuu');
      expect(SearchService.normalizeText('Ç ç Educação Saúde'),
          'c c educacao saude');
      expect(SearchService.normalizeText('Clínica São José'),
          'clinica sao jose');
    });
  });

  group('SearchService.searchExpenses', () {
    late AppDatabase db;
    late SearchService service;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = SearchService(db.expenseDao, db.receiptDao);

      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'e1',
          date: DateTime(2025, 2, 10),
          category: 'saude',
          amountInCents: 35000,
          description: 'Consulta Oftalmológica',
          beneficiario: const Value('Clínica Visão'),
          createdAt: DateTime(2025, 2, 10),
        ),
      );
      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'e2',
          date: DateTime(2025, 5, 15),
          category: 'educacao',
          amountInCents: 120000,
          description: 'Mensalidade Pós-Graduação',
          beneficiario: const Value('Fundação Universitária'),
          createdAt: DateTime(2025, 5, 15),
        ),
      );
      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'e3',
          date: DateTime(2025, 8, 20),
          category: 'previdenciaPrivada',
          amountInCents: 80000,
          description: 'Aporte PGBL',
          beneficiario: const Value('Banco Previdência'),
          createdAt: DateTime(2025, 8, 20),
        ),
      );
      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'e-deleted',
          date: DateTime(2025, 6),
          category: 'saude',
          amountInCents: 50000,
          description: 'Consulta Removida',
          beneficiario: const Value('Clínica Visão'),
          createdAt: DateTime(2025, 6),
        ),
      );
      await db.expenseDao.softDelete('e-deleted');

      // Attach receipts only to e1 and e3.
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'r1',
          expenseId: 'e1',
          localPath: '/docs/r1.jpg',
          createdAt: DateTime(2025, 2, 10),
        ),
      );
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'r3',
          expenseId: 'e3',
          localPath: '/docs/r3.jpg',
          createdAt: DateTime(2025, 8, 20),
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('default filter excludes soft-deleted and sorts by date desc',
        () async {
      final results = await service.searchExpenses(const SearchFilter());
      expect(results.map((e) => e.id), ['e3', 'e2', 'e1']);
    });

    test('filters by categories, date range, and amount range', () async {
      final byCategory = await service.searchExpenses(
        const SearchFilter(
          categories: [DeductionCategory.saude, DeductionCategory.educacao],
        ),
      );
      expect(byCategory.map((e) => e.id), ['e2', 'e1']);

      final byDate = await service.searchExpenses(
        SearchFilter(
          dateFrom: DateTime(2025, 3),
          dateTo: DateTime(2025, 8, 20),
        ),
      );
      expect(byDate.map((e) => e.id), ['e3', 'e2']);

      final byAmount = await service.searchExpenses(
        const SearchFilter(amountMinCents: 40000, amountMaxCents: 100000),
      );
      expect(byAmount.map((e) => e.id), ['e3']);
    });

    test('supports all 5 SearchSortOrder variants', () async {
      final dateAsc = await service.searchExpenses(
        const SearchFilter(sortOrder: SearchSortOrder.dateAsc),
      );
      expect(dateAsc.map((e) => e.id), ['e1', 'e2', 'e3']);

      final amountDesc = await service.searchExpenses(
        const SearchFilter(sortOrder: SearchSortOrder.amountDesc),
      );
      expect(amountDesc.map((e) => e.id), ['e2', 'e3', 'e1']);

      final amountAsc = await service.searchExpenses(
        const SearchFilter(sortOrder: SearchSortOrder.amountAsc),
      );
      expect(amountAsc.map((e) => e.id), ['e1', 'e3', 'e2']);

      final categoryAz = await service.searchExpenses(
        const SearchFilter(sortOrder: SearchSortOrder.categoryAz),
      );
      expect(categoryAz.map((e) => e.id), ['e2', 'e3', 'e1']);
    });

    test('matches query accent-insensitively on description and beneficiario',
        () async {
      final byDescription = await service.searchExpenses(
        const SearchFilter(query: 'pos-graduacao'),
      );
      expect(byDescription.map((e) => e.id), ['e2']);

      final byBeneficiario = await service.searchExpenses(
        const SearchFilter(query: 'CLINICA VISAO'),
      );
      expect(byBeneficiario.map((e) => e.id), ['e1']);

      final withAccentsQuery = await service.searchExpenses(
        const SearchFilter(query: 'Previdência'),
      );
      expect(withAccentsQuery.map((e) => e.id), ['e3']);
    });

    test('filters by SearchReceiptFilter all, withReceipt, withoutReceipt',
        () async {
      final all = await service.searchExpenses(const SearchFilter());
      expect(all.map((e) => e.id), ['e3', 'e2', 'e1']);

      final withReceipt = await service.searchExpenses(
        const SearchFilter(receiptFilter: SearchReceiptFilter.withReceipt),
      );
      expect(withReceipt.map((e) => e.id), ['e3', 'e1']);

      final withoutReceipt = await service.searchExpenses(
        const SearchFilter(receiptFilter: SearchReceiptFilter.withoutReceipt),
      );
      expect(withoutReceipt.map((e) => e.id), ['e2']);
    });
  });
}
