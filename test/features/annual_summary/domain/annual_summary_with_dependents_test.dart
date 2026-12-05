import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/deduction_caps.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = AnnualSummaryService();
  const year = 2025;
  const eduCap = 356150; // R$ 3.561,50

  var idCounter = 0;

  Expense makeExpense({
    required String category,
    required int amountInCents,
    String? dependentId,
    DateTime? date,
  }) {
    final now = date ?? DateTime(year, 6, 15);
    idCounter++;
    return Expense(
      id: 'exp-$idCounter-$amountInCents',
      date: now,
      category: category,
      amountInCents: amountInCents,
      description: 'Test expense',
      dependentId: dependentId,
      origem: 'MANUAL',
      createdAt: now,
    );
  }

  Dependent makeDependent({
    required String id,
    required String name,
    String relationship = 'filho',
    DateTime? deletedAt,
  }) {
    return Dependent(
      id: id,
      name: name,
      relationship: relationship,
      birthDate: DateTime(2016, 5, 10),
      createdAt: DateTime(2025),
      deletedAt: deletedAt,
    );
  }

  group('AnnualSummaryService with dependents', () {
    test('zero dependents — no dependent deduction', () {
      final expenses = [
        makeExpense(category: 'saude', amountInCents: 100000),
      ];

      final result = service.computeSync(expenses, year);

      expect(result.dependentCount, 0);
      expect(result.dependentDeductionInCents, 0);
      expect(result.totalDeductibleInCents, 100000);
    });

    test('one dependent — adds fixed deduction', () {
      final expenses = [
        makeExpense(category: 'saude', amountInCents: 100000),
      ];

      final result = service.computeSync(expenses, year, dependentCount: 1);

      final perDep = DeductionCaps.dependentDeductionFor(year);
      expect(result.dependentCount, 1);
      expect(result.dependentDeductionInCents, perDep);
      expect(result.totalDeductibleInCents, 100000 + perDep);
    });

    test('three dependents — multiplied deduction', () {
      final expenses = [
        makeExpense(category: 'saude', amountInCents: 50000),
      ];

      final result = service.computeSync(expenses, year, dependentCount: 3);

      final perDep = DeductionCaps.dependentDeductionFor(year);
      expect(result.dependentCount, 3);
      expect(result.dependentDeductionInCents, perDep * 3);
      expect(result.totalDeductibleInCents, 50000 + perDep * 3);
    });

    test('no expenses but has dependents — not empty', () {
      final result = service.computeSync([], year, dependentCount: 2);

      expect(result.isEmpty, false);
      expect(result.categories, isEmpty);
      expect(result.dependentCount, 2);
      expect(
        result.dependentDeductionInCents,
        DeductionCaps.dependentDeductionFor(year) * 2,
      );
      expect(
        result.totalDeductibleInCents,
        result.dependentDeductionInCents,
      );
    });

    group('per-person education deduction cap', () {
      test(
        'Titular over cap and dependent under cap — unused cap does not '
        'transfer',
        () {
          final depA = makeDependent(id: 'dep-a', name: 'Ana');
          final expenses = [
            makeExpense(
              category: 'educacao',
              amountInCents: 600000, // R$ 6.000,00 (Titular)
            ),
            makeExpense(
              category: 'educacao',
              amountInCents: 100000, // R$ 1.000,00 (Dep A)
              dependentId: depA.id,
            ),
          ];

          final result = service.computeSync(
            expenses,
            year,
            dependentCount: 1,
            dependentsById: {depA.id: depA},
          );

          final educ = result.categories.firstWhere(
            (c) => c.category == DeductionCategory.educacao,
          );
          expect(educ.totalInCents, 700000);
          expect(educ.deductibleInCents, eduCap + 100000); // 456150
          expect(educ.surplusInCents, 600000 - eduCap); // 243850
          expect(educ.capInCents, eduCap * 2);

          expect(educ.personBreakdowns, hasLength(2));
          final titular = educ.personBreakdowns[0];
          expect(titular.dependentId, isNull);
          expect(titular.personName, 'Titular');
          expect(titular.displayLabel, 'Titular');
          expect(titular.totalInCents, 600000);
          expect(titular.deductibleInCents, eduCap);
          expect(titular.capInCents, eduCap);
          expect(titular.surplusInCents, 600000 - eduCap);
          expect(titular.isDeleted, isFalse);

          final ana = educ.personBreakdowns[1];
          expect(ana.dependentId, depA.id);
          expect(ana.personName, 'Ana');
          expect(ana.displayLabel, 'Ana');
          expect(ana.totalInCents, 100000);
          expect(ana.deductibleInCents, 100000);
          expect(ana.capInCents, eduCap);
          expect(ana.surplusInCents, isNull);
          expect(ana.isDeleted, isFalse);
        },
      );

      test(
        'registered dependents without education expenses do not expand '
        'Titular cap',
        () {
          final expenses = [
            makeExpense(
              category: 'educacao',
              amountInCents: 900000, // R$ 9.000,00 (Titular only)
            ),
          ];

          final result = service.computeSync(
            expenses,
            year,
            dependentCount: 2,
          );

          final educ = result.categories.firstWhere(
            (c) => c.category == DeductionCategory.educacao,
          );
          expect(educ.capInCents, eduCap);
          expect(educ.deductibleInCents, eduCap);
          expect(educ.surplusInCents, 900000 - eduCap);
          expect(educ.personBreakdowns, hasLength(1));
          expect(educ.personBreakdowns.single.dependentId, isNull);
        },
      );

      test('multiple education expenses for the same person are summed before '
          'capping', () {
        final depA = makeDependent(id: 'dep-a', name: 'Bruno');
        final expenses = [
          makeExpense(
            category: 'educacao',
            amountInCents: 140000,
            dependentId: depA.id,
          ),
          makeExpense(
            category: 'educacao',
            amountInCents: 140000,
            dependentId: depA.id,
          ),
          makeExpense(
            category: 'educacao',
            amountInCents: 140000,
            dependentId: depA.id,
          ),
        ];

        final result = service.computeSync(
          expenses,
          year,
          dependentCount: 1,
          dependentsById: {depA.id: depA},
        );

        final educ = result.categories.firstWhere(
          (c) => c.category == DeductionCategory.educacao,
        );
        expect(educ.totalInCents, 420000);
        expect(educ.deductibleInCents, eduCap);
        expect(educ.surplusInCents, 420000 - eduCap);
        expect(educ.capInCents, eduCap);
        expect(educ.personBreakdowns, hasLength(1));
        expect(educ.personBreakdowns.single.count, 3);
        expect(educ.personBreakdowns.single.surplusInCents, 63850);
      });

      test('multiple people each within their individual cap', () {
        final depA = makeDependent(id: 'dep-a', name: 'Carlos');
        final depB = makeDependent(id: 'dep-b', name: 'Alice');
        final expenses = [
          makeExpense(
            category: 'educacao',
            amountInCents: 300000, // Titular
          ),
          makeExpense(
            category: 'educacao',
            amountInCents: 350000, // Carlos
            dependentId: depA.id,
          ),
          makeExpense(
            category: 'educacao',
            amountInCents: 250000, // Alice
            dependentId: depB.id,
          ),
        ];

        final result = service.computeSync(
          expenses,
          year,
          dependentCount: 2,
          dependentsById: {depA.id: depA, depB.id: depB},
        );

        final educ = result.categories.firstWhere(
          (c) => c.category == DeductionCategory.educacao,
        );
        expect(educ.totalInCents, 900000);
        expect(educ.deductibleInCents, 900000);
        expect(educ.surplusInCents, isNull);
        expect(educ.capInCents, eduCap * 3);
        // Ordering: Titular first, then Alice, then Carlos (alphabetical).
        expect(
          educ.personBreakdowns.map((p) => p.personName),
          ['Titular', 'Alice', 'Carlos'],
        );
      });

      test(
        'soft-deleted dependent retains individual cap and displays as removed',
        () async {
          final removedDep = makeDependent(
            id: 'dep-old',
            name: 'Marina',
            deletedAt: DateTime(2025, 11),
          );
          final expenses = [
            makeExpense(
              category: 'educacao',
              amountInCents: 400000,
              dependentId: removedDep.id,
            ),
            makeExpense(
              category: 'educacao',
              amountInCents: 200000,
              dependentId: 'dep-orphan',
            ),
          ];

          final result = await service.computeAsync(
            expenses,
            year,
            dependentsById: {removedDep.id: removedDep},
          );

          final educ = result.categories.firstWhere(
            (c) => c.category == DeductionCategory.educacao,
          );
          expect(educ.totalInCents, 600000);
          expect(educ.deductibleInCents, eduCap + 200000);
          expect(educ.surplusInCents, 400000 - eduCap);
          expect(educ.capInCents, eduCap * 2);
          expect(educ.personBreakdowns, hasLength(2));

          // Alphabetical: 'Dependente removido' before 'Marina'
          final orphan = educ.personBreakdowns[0];
          expect(orphan.dependentId, 'dep-orphan');
          expect(orphan.personName, 'Dependente removido');
          expect(orphan.displayLabel, 'Dependente removido');
          expect(orphan.isDeleted, isTrue);
          expect(orphan.surplusInCents, isNull);

          final marina = educ.personBreakdowns[1];
          expect(marina.dependentId, removedDep.id);
          expect(marina.personName, 'Marina');
          expect(marina.displayLabel, 'Marina (removido)');
          expect(marina.isDeleted, isTrue);
          expect(marina.deductibleInCents, eduCap);
          expect(marina.surplusInCents, 400000 - eduCap);
        },
      );
    });
  });

  group('DeductionCaps.dependentDeductionFor', () {
    test('known year returns correct value', () {
      expect(DeductionCaps.dependentDeductionFor(2025), 227508);
    });

    test('unknown year falls back to default', () {
      expect(DeductionCaps.dependentDeductionFor(2030), 227508);
    });
  });
}
