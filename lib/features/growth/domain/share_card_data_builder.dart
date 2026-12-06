import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';

/// Builds privacy-safe [ShareCardData] from annual summary and readiness state.
class ShareCardDataBuilder {
  const ShareCardDataBuilder();

  /// Builds [ShareCardData] with monetary display disabled by default.
  ShareCardData build({
    required AnnualSummary summary,
    required TaxReadinessReport readiness,
    RefundSimulation? simulation,
    ShareCardFormat format = ShareCardFormat.square,
  }) {
    final score = readiness.score.clamp(0, 100);
    final evaluated = readiness.evaluatedExpenseCount < 0
        ? 0
        : readiness.evaluatedExpenseCount;
    final organizedReceipts = (evaluated - readiness.missingReceipts.length)
        .clamp(0, evaluated);
    final activeCategories = summary.categories.length;
    final savings =
        simulation != null && simulation.estimatedRefundInCents > 0
        ? simulation.estimatedRefundInCents
        : null;

    return ShareCardData(
      fiscalYear: summary.fiscalYear,
      readinessScore: score,
      organizedReceiptsCount: organizedReceipts,
      activeCategoriesCount: activeCategories,
      estimatedSavingsInCents: savings,
      format: format,
    );
  }

  /// Adjusts the summary deductible total with the dynamic 12% PGBL cap
  /// for [grossIncomeInCents], matching `RefundSimulationCard`.
  static int effectiveTotalDeductibleInCents(
    AnnualSummary summary,
    int grossIncomeInCents,
  ) {
    final pgbl = summary.categories
        .where((c) => c.category == DeductionCategory.previdenciaPrivada)
        .firstOrNull;
    if (pgbl == null) return summary.totalDeductibleInCents;

    final config = FiscalYearTaxConfig.resolve(summary.fiscalYear).config;
    final safeGross = grossIncomeInCents < 0 ? 0 : grossIncomeInCents;
    final livePgblCap = (safeGross * config.pgblMaxRatePercent / 100).round();
    final livePgblDeductible = pgbl.totalInCents.clamp(0, livePgblCap);

    return summary.totalDeductibleInCents -
        pgbl.deductibleInCents +
        livePgblDeductible;
  }
}
