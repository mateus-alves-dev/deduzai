import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  ExpensesCompanion makeExpense({
    required String id,
    DateTime? date,
    String category = 'saude',
    int amountInCents = 10000,
    String description = 'Consulta médica',
    String? beneficiario,
    String? cnpj,
    String? receiptPath,
    String? origem,
    String? dependentId,
  }) {
    final now = date ?? DateTime(2025, 6, 15);
    return ExpensesCompanion.insert(
      id: id,
      date: now,
      category: category,
      amountInCents: amountInCents,
      description: description,
      beneficiario: Value(beneficiario),
      cnpj: Value(cnpj),
      dependentId: Value(dependentId),
      receiptPath: Value(receiptPath),
      origem: origem != null ? Value(origem) : const Value.absent(),
      createdAt: now,
    );
  }

  group('ExpenseDao', () {
    test('insertExpense and getAll return inserted active expenses', () async {
      await db.expenseDao.insertExpense(
        makeExpense(
          id: 'e1',
          beneficiario: 'Clínica Vida',
          cnpj: '12345678000190',
        ),
      );

      final all = await db.expenseDao.getAll();
      expect(all, hasLength(1));
      expect(all.first.id, 'e1');
      expect(all.first.beneficiario, 'Clínica Vida');
      expect(all.first.cnpj, '12345678000190');
      expect(all.first.origem, 'MANUAL');
      expect(all.first.deletedAt, isNull);
    });

    test('updateExpense replaces existing fields', () async {
      await db.expenseDao.insertExpense(
        makeExpense(id: 'e1', description: 'Original'),
      );

      final existing = (await db.expenseDao.getAll()).single;
      final updated = await db.expenseDao.updateExpense(
        existing
            .copyWith(
              amountInCents: 25000,
              description: 'Atualizado',
              updatedAt: Value(DateTime(2025, 6, 16)),
            )
            .toCompanion(true),
      );

      expect(updated, isTrue);
      final reloaded = (await db.expenseDao.getAll()).single;
      expect(reloaded.amountInCents, 25000);
      expect(reloaded.description, 'Atualizado');
      expect(reloaded.updatedAt, isNotNull);
    });

    test('softDelete excludes expense from getAll and watchAll', () async {
      await db.expenseDao.insertExpense(makeExpense(id: 'e1'));
      await db.expenseDao.insertExpense(makeExpense(id: 'e2'));

      await db.expenseDao.softDelete('e1');

      final all = await db.expenseDao.getAll();
      expect(all.map((e) => e.id), ['e2']);

      final watched = await db.expenseDao.watchAll().first;
      expect(watched.map((e) => e.id), ['e2']);
    });

    test('watchAll emits updates on insert and softDelete', () async {
      final stream = db.expenseDao.watchAll();
      final futureEmissions = stream.take(3).toList();

      await Future<void>.delayed(Duration.zero);
      await db.expenseDao.insertExpense(makeExpense(id: 'e1'));
      await Future<void>.delayed(Duration.zero);
      await db.expenseDao.softDelete('e1');

      final emissions = await futureEmissions;
      expect(emissions[0], isEmpty);
      expect(emissions[1].map((e) => e.id), ['e1']);
      expect(emissions[2], isEmpty);
    });

    test(
      'watchByYear filters by [Jan 1, next Jan 1) ordered date desc '
      'and excludes soft-deleted',
      () async {
        await db.expenseDao.insertExpense(
          makeExpense(id: 'prev', date: DateTime(2024, 12, 31, 23, 59, 59)),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'start', date: DateTime(2025)),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'mid', date: DateTime(2025, 7, 10)),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'end', date: DateTime(2025, 12, 31, 23, 59, 59)),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'next', date: DateTime(2026)),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'deleted', date: DateTime(2025, 8)),
        );
        await db.expenseDao.softDelete('deleted');

        final result = await db.expenseDao.watchByYear(2025).first;
        expect(result.map((e) => e.id), ['end', 'mid', 'start']);
      },
    );

    test('watchById returns active expense and null when missing or deleted',
        () async {
      expect(await db.expenseDao.watchById('missing').first, isNull);

      await db.expenseDao.insertExpense(makeExpense(id: 'e1'));
      final found = await db.expenseDao.watchById('e1').first;
      expect(found?.id, 'e1');

      await db.expenseDao.softDelete('e1');
      expect(await db.expenseDao.watchById('e1').first, isNull);
    });

    test('getByMonth enforces [start, end) boundaries including December',
        () async {
      await db.expenseDao.insertExpense(
        makeExpense(id: 'nov', date: DateTime(2025, 11, 30, 23, 59, 59)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'dec-start', date: DateTime(2025, 12)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'dec-end', date: DateTime(2025, 12, 31, 23, 59, 59)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'jan-next', date: DateTime(2026)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'dec-deleted', date: DateTime(2025, 12, 15)),
      );
      await db.expenseDao.softDelete('dec-deleted');

      final dec = await db.expenseDao.getByMonth(2025, 12);
      expect(dec.map((e) => e.id), unorderedEquals(['dec-start', 'dec-end']));
    });

    test('getByYearUpToMonth includes Jan 1 through end of target month',
        () async {
      await db.expenseDao.insertExpense(
        makeExpense(id: 'prev-year', date: DateTime(2024, 12, 31)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'jan', date: DateTime(2025)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'mar-end', date: DateTime(2025, 3, 31, 23, 59, 59)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'apr-start', date: DateTime(2025, 4)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'feb-deleted', date: DateTime(2025, 2, 10)),
      );
      await db.expenseDao.softDelete('feb-deleted');

      final ytd = await db.expenseDao.getByYearUpToMonth(2025, 3);
      expect(ytd.map((e) => e.id), unorderedEquals(['jan', 'mar-end']));
    });

    test('countExpensesInMonth counts active expenses in month and 0 if empty',
        () async {
      expect(await db.expenseDao.countExpensesInMonth(2025, 5), 0);

      await db.expenseDao.insertExpense(
        makeExpense(id: 'apr', date: DateTime(2025, 4, 30, 23, 59, 59)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'may-1', date: DateTime(2025, 5)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'may-2', date: DateTime(2025, 5, 31, 23, 59, 59)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'may-del', date: DateTime(2025, 5, 15)),
      );
      await db.expenseDao.insertExpense(
        makeExpense(id: 'jun', date: DateTime(2025, 6)),
      );
      await db.expenseDao.softDelete('may-del');

      expect(await db.expenseDao.countExpensesInMonth(2025, 5), 2);
    });

    test(
      'persists dependentId and countByDependentId counts only non-deleted '
      'expenses linked to that dependent',
      () async {
        expect(await db.expenseDao.countByDependentId('dep-1'), 0);

        await db.expenseDao.insertExpense(
          makeExpense(id: 'e-titular'),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'e-dep1-a', dependentId: 'dep-1'),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'e-dep1-b', dependentId: 'dep-1'),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'e-dep1-del', dependentId: 'dep-1'),
        );
        await db.expenseDao.insertExpense(
          makeExpense(id: 'e-dep2', dependentId: 'dep-2'),
        );
        await db.expenseDao.softDelete('e-dep1-del');

        final loaded = await db.expenseDao.watchById('e-dep1-a').first;
        expect(loaded?.dependentId, 'dep-1');
        final titular = await db.expenseDao.watchById('e-titular').first;
        expect(titular?.dependentId, isNull);

        expect(await db.expenseDao.countByDependentId('dep-1'), 2);
        expect(await db.expenseDao.countByDependentId('dep-2'), 1);
        expect(await db.expenseDao.countByDependentId('dep-none'), 0);
      },
    );

    group('searchFiltered', () {
      setUp(() async {
        await db.expenseDao.insertExpense(
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 1, 10),
            amountInCents: 30000,
          ),
        );
        await db.expenseDao.insertExpense(
          makeExpense(
            id: 'e2',
            date: DateTime(2025, 3, 20),
            category: 'educacao',
          ),
        );
        await db.expenseDao.insertExpense(
          makeExpense(
            id: 'e3',
            date: DateTime(2025, 6, 5),
            category: 'previdenciaPrivada',
            amountInCents: 50000,
          ),
        );
        await db.expenseDao.insertExpense(
          makeExpense(
            id: 'e4',
            date: DateTime(2025, 4, 15),
            amountInCents: 20000,
          ),
        );
        await db.expenseDao.softDelete('e4');
      });

      test('filters by categories, date range, and amount range', () async {
        final byCategory = await db.expenseDao.searchFiltered(
          categories: ['saude', 'educacao'],
        );
        expect(byCategory.map((e) => e.id), ['e2', 'e1']);

        final byDate = await db.expenseDao.searchFiltered(
          dateFrom: DateTime(2025, 2),
          dateTo: DateTime(2025, 6, 5),
        );
        expect(byDate.map((e) => e.id), ['e3', 'e2']);

        final byAmount = await db.expenseDao.searchFiltered(
          amountMin: 15000,
          amountMax: 40000,
        );
        expect(byAmount.map((e) => e.id), ['e1']);

        final combined = await db.expenseDao.searchFiltered(
          categories: ['educacao', 'previdenciaPrivada'],
          dateFrom: DateTime(2025, 3, 20),
          dateTo: DateTime(2025, 6, 5),
          amountMin: 10000,
          amountMax: 50000,
        );
        expect(combined.map((e) => e.id), ['e3', 'e2']);
      });

      test('supports all 5 SearchSortOrder variants', () async {
        final dateDesc = await db.expenseDao.searchFiltered();
        expect(dateDesc.map((e) => e.id), ['e3', 'e2', 'e1']);

        final dateAsc = await db.expenseDao.searchFiltered(
          sort: SearchSortOrder.dateAsc,
        );
        expect(dateAsc.map((e) => e.id), ['e1', 'e2', 'e3']);

        final amountDesc = await db.expenseDao.searchFiltered(
          sort: SearchSortOrder.amountDesc,
        );
        expect(amountDesc.map((e) => e.id), ['e3', 'e1', 'e2']);

        final amountAsc = await db.expenseDao.searchFiltered(
          sort: SearchSortOrder.amountAsc,
        );
        expect(amountAsc.map((e) => e.id), ['e2', 'e1', 'e3']);

        final categoryAz = await db.expenseDao.searchFiltered(
          sort: SearchSortOrder.categoryAz,
        );
        // educacao < previdenciaPrivada < saude
        expect(categoryAz.map((e) => e.id), ['e2', 'e3', 'e1']);
      });
    });
  });
}
