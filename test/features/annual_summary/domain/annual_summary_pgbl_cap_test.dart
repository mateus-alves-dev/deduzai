import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = AnnualSummaryService();
  const year = 2025;

  Expense makeExpense({
    required String category,
    required int amountInCents,
    String? id,
  }) {
    final now = DateTime(year, 6, 15);
    return Expense(
      id: id ?? 'exp-$category-$amountInCents',
      date: now,
      category: category,
      amountInCents: amountInCents,
      description: 'Test expense',
      origem: 'MANUAL',
      createdAt: now,
    );
  }

  group('AnnualSummaryService — PGBL 12% deduction cap', () {
    test('within 12% cap — full PGBL is deductible with no surplus', () {
      // Gross R$ 100.000,00 -> 12% cap = R$ 12.000,00; PGBL = R$ 10.000,00.
      final expenses = [
        makeExpense(
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1000000,
        ),
      ];

      final result = service.computeSync(
        expenses,
        year,
        grossIncomeInCents: 10000000,
      );

      final pgbl = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgbl.capInCents, 1200000);
      expect(pgbl.deductibleInCents, 1000000);
      expect(pgbl.surplusInCents, isNull);
      expect(result.totalInCents, 1000000);
      expect(result.totalDeductibleInCents, 1000000);
    });

    test('exceeding 12% cap — caps deductible and records surplus', () {
      // Gross R$ 100.000,00 -> 12% cap = R$ 12.000,00; PGBL = R$ 15.000,00.
      final expenses = [
        makeExpense(
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1500000,
        ),
        makeExpense(
          category: DeductionCategory.saude.name,
          amountInCents: 500000,
        ),
      ];

      final result = service.computeSync(
        expenses,
        year,
        grossIncomeInCents: 10000000,
      );

      final pgbl = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgbl.capInCents, 1200000);
      expect(pgbl.deductibleInCents, 1200000);
      expect(pgbl.surplusInCents, 300000);
      expect(result.totalInCents, 2000000);
      // R$ 12.000 PGBL + R$ 5.000 Saúde = R$ 17.000
      expect(result.totalDeductibleInCents, 1700000);
    });

    test('missing gross income — no PGBL cap applied', () {
      final expenses = [
        makeExpense(
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1500000,
        ),
      ];

      final result = service.computeSync(expenses, year);

      final pgbl = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgbl.capInCents, isNull);
      expect(pgbl.deductibleInCents, 1500000);
      expect(pgbl.surplusInCents, isNull);
      expect(result.totalDeductibleInCents, 1500000);
    });

    test('zero or negative gross income — no PGBL cap applied', () {
      final expenses = [
        makeExpense(
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1500000,
        ),
      ];

      final zeroResult = service.computeSync(
        expenses,
        year,
        grossIncomeInCents: 0,
      );
      final pgblZero = zeroResult.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgblZero.capInCents, isNull);
      expect(pgblZero.deductibleInCents, 1500000);
      expect(pgblZero.surplusInCents, isNull);

      final negativeResult = service.computeSync(
        expenses,
        year,
        grossIncomeInCents: -500000,
      );
      final pgblNeg = negativeResult.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgblNeg.capInCents, isNull);
      expect(pgblNeg.deductibleInCents, 1500000);
    });

    test('computeAsync executes in background isolate with PGBL cap', () async {
      final expenses = [
        makeExpense(
          category: DeductionCategory.previdenciaPrivada.name,
          amountInCents: 1500000,
          id: 'pgbl-1',
        ),
        makeExpense(
          category: DeductionCategory.educacao.name,
          amountInCents: 400000,
          id: 'edu-1',
        ),
      ];

      final result = await service.computeAsync(
        expenses,
        year,
        dependentCount: 1,
        grossIncomeInCents: 10000000,
      );

      final pgbl = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.previdenciaPrivada,
      );
      expect(pgbl.capInCents, 1200000);
      expect(pgbl.deductibleInCents, 1200000);
      expect(pgbl.surplusInCents, 300000);

      // Education is capped per person: single Titular expense of R$ 4.000,00
      // is capped at R$ 3.561,50 (356150) with surplus 43850 even with 1
      // dependent who has no education expenses.
      final edu = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.educacao,
      );
      expect(edu.deductibleInCents, 356150);
      expect(edu.surplusInCents, 400000 - 356150);

      // Total deductible = 1200000 + 356150 + 227508 = 1783658
      expect(result.totalDeductibleInCents, 1200000 + 356150 + 227508);
    });
  });
}
