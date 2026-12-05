import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/deduction_caps.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = MonthlySummaryService(AnnualSummaryService());
  const year = 2025;

  Expense makeExpense({
    required String id,
    required String category,
    required int amountInCents,
    required DateTime date,
    String? dependentId,
  }) {
    return Expense(
      id: id,
      date: date,
      category: category,
      amountInCents: amountInCents,
      description: 'Despesa $id',
      dependentId: dependentId,
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  group('MonthlySummaryService', () {
    test('aggregates monthly vs YTD categories and evaluates YTD education cap',
        () {
      // Education cap in 2025 is R$ 3.561,50 (356150 cents).
      // Monthly education spend (100000) is under cap, while YTD (400000)
      // exceeds the annual cap.
      final monthExpenses = [
        makeExpense(
          id: 'm1',
          category: 'educacao',
          amountInCents: 100000,
          date: DateTime(year, 4, 5),
        ),
        makeExpense(
          id: 'm2',
          category: 'saude',
          amountInCents: 50000,
          date: DateTime(year, 4, 12),
        ),
      ];
      final prevMonthExpenses = [
        makeExpense(
          id: 'p1',
          category: 'educacao',
          amountInCents: 100000,
          date: DateTime(year, 3, 5),
        ),
      ];
      final ytdExpenses = [
        makeExpense(
          id: 'y1',
          category: 'educacao',
          amountInCents: 100000,
          date: DateTime(year, 1, 5),
        ),
        makeExpense(
          id: 'y2',
          category: 'educacao',
          amountInCents: 100000,
          date: DateTime(year, 2, 5),
        ),
        ...prevMonthExpenses,
        ...monthExpenses,
      ];

      final result = service.computeMonthly(
        monthExpenses: monthExpenses,
        prevMonthExpenses: prevMonthExpenses,
        yearToDateExpenses: ytdExpenses,
        year: year,
        month: 4,
      );

      expect(result.year, year);
      expect(result.month, 4);
      expect(result.isEmpty, isFalse);
      expect(result.totalInCents, 150000);
      expect(result.prevMonthTotalInCents, 100000);
      expect(result.percentChangeVsPrev, closeTo(50.0, 0.001));

      final monthlyEdu = result.categories.firstWhere(
        (c) => c.category == DeductionCategory.educacao,
      );
      expect(monthlyEdu.totalInCents, 100000);
      expect(monthlyEdu.surplusInCents, isNull);

      final ytdEdu = result.ytdCategories.firstWhere(
        (c) => c.category == DeductionCategory.educacao,
      );
      final cap = DeductionCaps.capFor(DeductionCategory.educacao, year)!;
      expect(ytdEdu.totalInCents, 400000);
      expect(ytdEdu.deductibleInCents, cap);
      expect(ytdEdu.surplusInCents, 400000 - cap);
    });

    test('computes negative and zero percentChangeVsPrev accurately', () {
      final negative = service.computeMonthly(
        monthExpenses: [
          makeExpense(
            id: 'm1',
            category: 'saude',
            amountInCents: 50000,
            date: DateTime(year, 5, 10),
          ),
        ],
        prevMonthExpenses: [
          makeExpense(
            id: 'p1',
            category: 'saude',
            amountInCents: 100000,
            date: DateTime(year, 4, 10),
          ),
        ],
        yearToDateExpenses: const [],
        year: year,
        month: 5,
      );
      expect(negative.percentChangeVsPrev, closeTo(-50.0, 0.001));

      final zero = service.computeMonthly(
        monthExpenses: [
          makeExpense(
            id: 'm2',
            category: 'saude',
            amountInCents: 100000,
            date: DateTime(year, 5, 10),
          ),
        ],
        prevMonthExpenses: [
          makeExpense(
            id: 'p2',
            category: 'saude',
            amountInCents: 100000,
            date: DateTime(year, 4, 10),
          ),
        ],
        yearToDateExpenses: const [],
        year: year,
        month: 5,
      );
      expect(zero.percentChangeVsPrev, closeTo(0.0, 0.001));
    });

    test('returns null percentChangeVsPrev when previous month has zero spend',
        () {
      final result = service.computeMonthly(
        monthExpenses: [
          makeExpense(
            id: 'm1',
            category: 'saude',
            amountInCents: 25000,
            date: DateTime(year, 1, 10),
          ),
        ],
        prevMonthExpenses: const [],
        yearToDateExpenses: const [],
        year: year,
        month: 1,
      );

      expect(result.prevMonthTotalInCents, 0);
      expect(result.percentChangeVsPrev, isNull);
      expect(result.isEmpty, isFalse);
    });

    test('sets isEmpty to true when month has no expenses', () {
      final result = service.computeMonthly(
        monthExpenses: const [],
        prevMonthExpenses: [
          makeExpense(
            id: 'p1',
            category: 'saude',
            amountInCents: 40000,
            date: DateTime(year, 5, 10),
          ),
        ],
        yearToDateExpenses: [
          makeExpense(
            id: 'p1',
            category: 'saude',
            amountInCents: 40000,
            date: DateTime(year, 5, 10),
          ),
        ],
        year: year,
        month: 6,
      );

      expect(result.isEmpty, isTrue);
      expect(result.totalInCents, 0);
      expect(result.categories, isEmpty);
      expect(result.ytdCategories, hasLength(1));
      expect(result.percentChangeVsPrev, closeTo(-100.0, 0.001));
    });

    test(
      'evaluates YTD education cap per person across Titular and dependents '
      '(including soft-deleted)',
      () {
        final cap = DeductionCaps.capFor(DeductionCategory.educacao, year)!;
        final depActive = Dependent(
          id: 'dep-a',
          name: 'Ana',
          relationship: 'filho',
          birthDate: DateTime(2016, 4, 10),
          createdAt: DateTime(2025),
        );
        final depDeleted = Dependent(
          id: 'dep-old',
          name: 'Pedro',
          relationship: 'filho',
          birthDate: DateTime(2014, 8, 20),
          createdAt: DateTime(2024),
          deletedAt: DateTime(2025, 3, 15),
        );

        final monthExpenses = [
          makeExpense(
            id: 'm-titular',
            category: 'educacao',
            amountInCents: 200000,
            date: DateTime(year, 5, 10),
          ),
          makeExpense(
            id: 'm-ana',
            category: 'educacao',
            amountInCents: 100000,
            date: DateTime(year, 5, 12),
            dependentId: depActive.id,
          ),
        ];

        final ytdExpenses = [
          // Titular YTD = 500000 (over 356150 cap -> surplus 143850)
          makeExpense(
            id: 'y-titular-1',
            category: 'educacao',
            amountInCents: 300000,
            date: DateTime(year, 2, 10),
          ),
          // Ana YTD = 200000 (under cap -> no surplus)
          makeExpense(
            id: 'y-ana-1',
            category: 'educacao',
            amountInCents: 100000,
            date: DateTime(year, 3, 10),
            dependentId: depActive.id,
          ),
          // Soft-deleted Pedro YTD = 150000 (under cap -> preserved)
          makeExpense(
            id: 'y-pedro-1',
            category: 'educacao',
            amountInCents: 150000,
            date: DateTime(year, 1, 15),
            dependentId: depDeleted.id,
          ),
          ...monthExpenses,
        ];

        final result = service.computeMonthly(
          monthExpenses: monthExpenses,
          prevMonthExpenses: const [],
          yearToDateExpenses: ytdExpenses,
          year: year,
          month: 5,
          dependentsById: {
            depActive.id: depActive,
            depDeleted.id: depDeleted,
          },
        );

        final ytdEdu = result.ytdCategories.firstWhere(
          (c) => c.category == DeductionCategory.educacao,
        );
        expect(ytdEdu.totalInCents, 850000);
        // Titular capped at cap + Ana 200000 + Pedro 150000
        expect(ytdEdu.deductibleInCents, cap + 200000 + 150000);
        expect(ytdEdu.surplusInCents, 500000 - cap);
        expect(ytdEdu.capInCents, cap * 3);
        expect(
          ytdEdu.personBreakdowns.map((p) => p.displayLabel),
          ['Titular', 'Ana', 'Pedro (removido)'],
        );
      },
    );
  });
}
