import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/dependent_label.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'annual_summary_service.g.dart';

@riverpod
AnnualSummaryService annualSummaryService(Ref ref) =>
    const AnnualSummaryService();

/// Top-level function for [compute] — runs [AnnualSummaryService] in a
/// background isolate so the UI thread stays responsive with large datasets.
AnnualSummary _computeInIsolate(
  (List<Expense>, int, int, int?, Map<String, Dependent>) args,
) {
  final (
    expenses,
    fiscalYear,
    dependentCount,
    grossIncomeInCents,
    dependentsById,
  ) = args;
  return const AnnualSummaryService().computeSync(
    expenses,
    fiscalYear,
    dependentCount: dependentCount,
    grossIncomeInCents: grossIncomeInCents,
    dependentsById: dependentsById,
  );
}

/// Aggregates a list of [Expense] rows into an [AnnualSummary], applying
/// deduction caps from [FiscalYearTaxConfig].
class AnnualSummaryService {
  const AnnualSummaryService();

  /// Computes the summary in a background isolate (use for large datasets).
  Future<AnnualSummary> computeAsync(
    List<Expense> expenses,
    int fiscalYear, {
    int dependentCount = 0,
    int? grossIncomeInCents,
    Map<String, Dependent> dependentsById = const {},
  }) => compute(
    _computeInIsolate,
    (
      expenses,
      fiscalYear,
      dependentCount,
      grossIncomeInCents,
      dependentsById,
    ),
  );

  /// Synchronous computation — fine for small datasets (e.g. single month).
  AnnualSummary computeSync(
    List<Expense> expenses,
    int fiscalYear, {
    int dependentCount = 0,
    int? grossIncomeInCents,
    Map<String, Dependent> dependentsById = const {},
  }) {
    final config = FiscalYearTaxConfig.resolve(fiscalYear).config;
    final caps = Map<DeductionCategory, int?>.of(config.categoryCapsInCents);

    // Apply PGBL (Previdência Privada) cap as configured % of gross annual
    // income whenever a positive gross annual income is provided.
    if (grossIncomeInCents != null && grossIncomeInCents > 0) {
      final pgblCap =
          (grossIncomeInCents * config.pgblMaxRatePercent / 100).round();
      caps[DeductionCategory.previdenciaPrivada] = pgblCap;
    }

    // Group expenses by DeductionCategory.
    final grouped = <DeductionCategory, List<Expense>>{};
    for (final expense in expenses) {
      final category = _parseCategory(expense.category);
      grouped.putIfAbsent(category, () => []).add(expense);
    }

    var totalInCents = 0;
    var totalDeductibleInCents = 0;
    final summaries = <CategorySummary>[];

    for (final entry in grouped.entries) {
      final category = entry.key;
      final categoryExpenses = entry.value
        ..sort((a, b) => b.date.compareTo(a.date));

      final rawTotal = categoryExpenses.fold(
        0,
        (sum, e) => sum + e.amountInCents,
      );

      final baseCap = caps[category];

      if (category == DeductionCategory.educacao && baseCap != null) {
        final personBreakdowns = _computePerPersonCap(
          categoryExpenses,
          baseCap,
          dependentsById,
        );
        final deductible = personBreakdowns.fold(
          0,
          (sum, p) => sum + p.deductibleInCents,
        );
        final totalSurplus = personBreakdowns.fold(
          0,
          (sum, p) => sum + (p.surplusInCents ?? 0),
        );
        final surplus = totalSurplus > 0 ? totalSurplus : null;
        final effectiveCap = baseCap * personBreakdowns.length;

        summaries.add(
          CategorySummary(
            category: category,
            totalInCents: rawTotal,
            deductibleInCents: deductible,
            capInCents: effectiveCap,
            surplusInCents: surplus,
            count: categoryExpenses.length,
            expenses: categoryExpenses,
            personBreakdowns: personBreakdowns,
          ),
        );

        totalInCents += rawTotal;
        totalDeductibleInCents += deductible;
      } else {
        final deductible =
            baseCap != null ? rawTotal.clamp(0, baseCap) : rawTotal;
        final surplus =
            (baseCap != null && rawTotal > baseCap) ? rawTotal - baseCap : null;

        summaries.add(
          CategorySummary(
            category: category,
            totalInCents: rawTotal,
            deductibleInCents: deductible,
            capInCents: baseCap,
            surplusInCents: surplus,
            count: categoryExpenses.length,
            expenses: categoryExpenses,
          ),
        );

        totalInCents += rawTotal;
        totalDeductibleInCents += deductible;
      }
    }

    // Add fixed dependent deduction.
    final perDependent = config.dependentDeductionInCents;
    final dependentDeduction = dependentCount * perDependent;
    totalDeductibleInCents += dependentDeduction;

    // Sort summaries by category label for a consistent display order.
    summaries.sort((a, b) => a.category.label.compareTo(b.category.label));

    return AnnualSummary(
      fiscalYear: fiscalYear,
      categories: summaries,
      totalInCents: totalInCents,
      totalDeductibleInCents: totalDeductibleInCents,
      dependentCount: dependentCount,
      dependentDeductionInCents: dependentDeduction,
    );
  }

  List<PersonCapSummary> _computePerPersonCap(
    List<Expense> categoryExpenses,
    int baseCap,
    Map<String, Dependent> dependentsById,
  ) {
    final byPerson = <String?, List<Expense>>{};
    for (final expense in categoryExpenses) {
      byPerson.putIfAbsent(expense.dependentId, () => []).add(expense);
    }

    final breakdowns = <PersonCapSummary>[];
    for (final entry in byPerson.entries) {
      final depId = entry.key;
      final personExpenses = entry.value;
      final personTotal = personExpenses.fold(
        0,
        (sum, e) => sum + e.amountInCents,
      );
      final personDeductible = personTotal.clamp(0, baseCap);
      final personSurplus =
          personTotal > baseCap ? personTotal - baseCap : null;
      final dep = depId != null ? dependentsById[depId] : null;
      final personName = resolveDependentLabel(
        depId,
        dependentsById,
        markDeleted: false,
      );
      final isDeleted = depId != null && (dep == null || dep.deletedAt != null);

      breakdowns.add(
        PersonCapSummary(
          dependentId: depId,
          personName: personName,
          totalInCents: personTotal,
          deductibleInCents: personDeductible,
          capInCents: baseCap,
          surplusInCents: personSurplus,
          count: personExpenses.length,
          isDeleted: isDeleted,
        ),
      );
    }

    // Deterministic ordering: Titular (null) first, then dependents
    // alphabetically by resolved display name (case-insensitive).
    breakdowns.sort((a, b) {
      if (a.dependentId == null && b.dependentId == null) return 0;
      if (a.dependentId == null) return -1;
      if (b.dependentId == null) return 1;
      final nameCmp = a.personName.toLowerCase().compareTo(
        b.personName.toLowerCase(),
      );
      if (nameCmp != 0) return nameCmp;
      return a.dependentId!.compareTo(b.dependentId!);
    });

    return breakdowns;
  }

  DeductionCategory _parseCategory(String raw) {
    return DeductionCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => DeductionCategory.saude,
    );
  }
}
