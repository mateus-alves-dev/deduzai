import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/features/annual_summary/domain/refund_simulation_service.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/domain/share_card_data_builder.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const builder = ShareCardDataBuilder();
  const simulationService = RefundSimulationService();

  Expense makeExpense({
    required String id,
    DeductionCategory category = DeductionCategory.saude,
    int amountInCents = 25000,
    String? beneficiario = 'Dra. Mariana Silva',
    String? cnpj = '12.345.678/0001-99',
    String? dependentId = 'dep-1',
  }) {
    final date = DateTime(2026, 4, 10);
    return Expense(
      id: id,
      date: date,
      category: category.name,
      amountInCents: amountInCents,
      description: 'Consulta particular CPF 123.456.789-00',
      beneficiario: beneficiario,
      cnpj: cnpj,
      dependentId: dependentId,
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  AnnualSummary makeSummary({
    int fiscalYear = 2026,
    int dependentCount = 2,
    int pgblTotalInCents = 0,
  }) {
    final saudeExpense = makeExpense(id: 'exp-1');
    final eduExpense = makeExpense(
      id: 'exp-2',
      category: DeductionCategory.educacao,
      amountInCents: 300000,
      beneficiario: 'Colégio Horizonte Ltda',
    );
    final categories = [
      CategorySummary(
        category: DeductionCategory.saude,
        totalInCents: saudeExpense.amountInCents,
        deductibleInCents: saudeExpense.amountInCents,
        count: 1,
        expenses: [saudeExpense],
      ),
      CategorySummary(
        category: DeductionCategory.educacao,
        totalInCents: eduExpense.amountInCents,
        deductibleInCents: eduExpense.amountInCents,
        count: 1,
        expenses: [eduExpense],
      ),
      if (pgblTotalInCents > 0)
        CategorySummary(
          category: DeductionCategory.previdenciaPrivada,
          totalInCents: pgblTotalInCents,
          deductibleInCents: pgblTotalInCents,
          count: 1,
          expenses: [
            makeExpense(
              id: 'exp-3',
              category: DeductionCategory.previdenciaPrivada,
              amountInCents: pgblTotalInCents,
            ),
          ],
        ),
    ];

    final totalInCents = categories.fold<int>(
      0,
      (sum, c) => sum + c.totalInCents,
    );
    final totalDeductible =
        categories.fold<int>(0, (sum, c) => sum + c.deductibleInCents) +
        (dependentCount * 227508);

    return AnnualSummary(
      fiscalYear: fiscalYear,
      categories: categories,
      totalInCents: totalInCents,
      totalDeductibleInCents: totalDeductible,
      dependentCount: dependentCount,
      dependentDeductionInCents: dependentCount * 227508,
    );
  }

  TaxReadinessReport makeReadiness({
    int fiscalYear = 2026,
    int score = 88,
    int evaluatedExpenseCount = 5,
    int missingReceiptsCount = 1,
  }) {
    final missing = List.generate(
      missingReceiptsCount,
      (i) => MissingReceiptIssue(
        expense: makeExpense(id: 'missing-$i'),
        reason: MissingReceiptReason.noReceiptAttached,
      ),
    );
    return TaxReadinessReport(
      fiscalYear: fiscalYear,
      score: score,
      evaluatedExpenseCount: evaluatedExpenseCount,
      isEmpty: evaluatedExpenseCount == 0,
      missingReceipts: missing,
    );
  }

  group('ShareCardDataBuilder', () {
    test(
      'enables privacy mode by default and populates milestones safely',
      () {
        final summary = makeSummary();
        final readiness = makeReadiness(
          score: 92,
          evaluatedExpenseCount: 6,
        );
        final simulation = simulationService.simulate(
          grossIncomeInCents: 15000000,
          totalDeductibleInCents: summary.totalDeductibleInCents,
          fiscalYear: summary.fiscalYear,
        );

        final data = builder.build(
          summary: summary,
          readiness: readiness,
          simulation: simulation,
        );

        expect(data.fiscalYear, 2026);
        expect(data.readinessScore, 92);
        expect(data.organizedReceiptsCount, 5);
        expect(data.activeCategoriesCount, 2);
        expect(data.format, ShareCardFormat.square);
        expect(data.showEstimatedSavings, isFalse);
        expect(data.canShowEstimatedSavings, isTrue);
        expect(data.isShowingEstimatedSavings, isFalse);
        expect(
          data.estimatedSavingsInCents,
          simulation.estimatedRefundInCents,
        );
      },
    );

    test('never leaks sensitive PII or fiscal identifiers', () {
      final summary = makeSummary();
      final readiness = makeReadiness();
      final simulation = simulationService.simulate(
        grossIncomeInCents: 18000000,
        totalDeductibleInCents: summary.totalDeductibleInCents,
        fiscalYear: 2026,
      );

      final data = builder.build(
        summary: summary,
        readiness: readiness,
        simulation: simulation,
      );
      final serialized = data.toString();

      expect(serialized, isNot(contains('123.456.789-00')));
      expect(serialized, isNot(contains('12.345.678/0001-99')));
      expect(serialized, isNot(contains('Dra. Mariana Silva')));
      expect(serialized, isNot(contains('Colégio Horizonte')));
      expect(serialized, isNot(contains('dep-1')));
      expect(serialized, isNot(contains('18000000')));
    });

    test(
      'disables estimated savings opt-in when simulation is missing or 0',
      () {
      final summary = makeSummary();
      final readiness = makeReadiness();

      final withoutSim = builder.build(
        summary: summary,
        readiness: readiness,
      );
      expect(withoutSim.estimatedSavingsInCents, isNull);
      expect(withoutSim.canShowEstimatedSavings, isFalse);
      expect(withoutSim.isShowingEstimatedSavings, isFalse);

      final zeroSavingsSim = RefundSimulation(
        grossIncomeInCents: 2000000,
        totalDeductibleInCents: summary.totalDeductibleInCents,
        taxableBaseInCents: 1000000,
        taxWithoutDeductionsInCents: 0,
        taxWithDeductionsInCents: 0,
        estimatedRefundInCents: 0,
        effectiveRatePercent: 0,
        simplifiedDiscountInCents: 400000,
        simplifiedDiscountCapInCents: 1675434,
        simplifiedTaxableBaseInCents: 1600000,
        simplifiedTaxInCents: 0,
        simplifiedEstimatedRefundInCents: 0,
        simplifiedEffectiveRatePercent: 0,
        recommendedRegime: TaxRegime.tie,
        savingsDeltaInCents: 0,
        requestedFiscalYear: 2026,
        effectiveFiscalYear: 2026,
        isFallbackTaxTable: false,
        isProvisionalTaxTable: false,
      );

      final withZeroSim = builder.build(
        summary: summary,
        readiness: readiness,
        simulation: zeroSavingsSim,
      );
      expect(withZeroSim.estimatedSavingsInCents, isNull);
      expect(withZeroSim.canShowEstimatedSavings, isFalse);
    });

    test('clamps readiness score and organized receipts count safely', () {
      final summary = makeSummary();
      final readiness = makeReadiness(
        score: 140,
        evaluatedExpenseCount: 1,
        missingReceiptsCount: 4,
      );

      final data = builder.build(
        summary: summary,
        readiness: readiness,
        format: ShareCardFormat.stories,
      );

      expect(data.readinessScore, 100);
      expect(data.organizedReceiptsCount, 0);
      expect(data.format, ShareCardFormat.stories);
    });

    test('effectiveTotalDeductibleInCents applies 12% PGBL cap to gross', () {
      // R$ 30.000 PGBL with R$ 100.000 gross -> PGBL capped at R$ 12.000
      final summary = makeSummary(
        dependentCount: 0,
        pgblTotalInCents: 3000000,
      );

      final effective = ShareCardDataBuilder.effectiveTotalDeductibleInCents(
        summary,
        10000000,
      );

      // Saúde (25.000 cents) + Educação (300.000 cents) + PGBL cap (1.200.000)
      expect(effective, 25000 + 300000 + 1200000);
    });
  });
}
