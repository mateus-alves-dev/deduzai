import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/dependent_label.dart';

/// Per-person deduction cap summary (used for individual caps such as
/// Educação). [dependentId] == `null` represents the primary taxpayer
/// ("Titular").
class PersonCapSummary {
  const PersonCapSummary({
    required this.dependentId,
    required this.personName,
    required this.totalInCents,
    required this.deductibleInCents,
    required this.count,
    this.capInCents,
    this.surplusInCents,
    this.isDeleted = false,
  });

  /// `null` for Titular; otherwise the linked dependent's UUID.
  final String? dependentId;

  /// Resolved name ("Titular", dependent's name, or fallback).
  final String personName;

  /// Raw total spent for this person in this category (centavos).
  final int totalInCents;

  /// Deductible amount after applying this person's individual cap (centavos).
  final int deductibleInCents;

  /// Individual cap applied for this person (centavos). Null means unlimited.
  final int? capInCents;

  /// Amount exceeding this person's individual cap (centavos). Null if not
  /// exceeded.
  final int? surplusInCents;

  /// Number of expenses attributed to this person in this category.
  final int count;

  /// Whether the linked dependent was soft-deleted (or is missing).
  final bool isDeleted;

  /// Display label including `" (removido)"` when [isDeleted] is true and
  /// [personName] is not already the orphaned fallback.
  String get displayLabel {
    if (dependentId == null) return titularLabel;
    if (isDeleted && personName != removedDependentFallbackLabel) {
      return '$personName (removido)';
    }
    return personName;
  }
}

/// Summary of deductible expenses for a single [DeductionCategory].
class CategorySummary {
  const CategorySummary({
    required this.category,
    required this.totalInCents,
    required this.deductibleInCents,
    required this.count,
    required this.expenses,
    this.capInCents,
    this.surplusInCents,
    this.personBreakdowns = const [],
  });

  final DeductionCategory category;

  /// Raw total of all expenses in this category (centavos).
  final int totalInCents;

  /// Deductible amount after applying the cap (centavos).
  final int deductibleInCents;

  /// Deduction ceiling for this category/year. Null means unlimited.
  final int? capInCents;

  /// Amount that exceeds the cap (centavos). Null when cap not exceeded.
  final int? surplusInCents;

  /// Number of expenses in this category.
  final int count;

  /// Individual expenses (ordered by date desc).
  final List<Expense> expenses;

  /// Optional per-person cap breakdown (populated for individually capped
  /// categories such as Educação).
  final List<PersonCapSummary> personBreakdowns;
}

/// Aggregated annual tax-deduction summary for a given [fiscalYear].
class AnnualSummary {
  const AnnualSummary({
    required this.fiscalYear,
    required this.categories,
    required this.totalInCents,
    required this.totalDeductibleInCents,
    this.dependentCount = 0,
    this.dependentDeductionInCents = 0,
  });

  final int fiscalYear;

  /// One entry per category that has at least one expense.
  final List<CategorySummary> categories;

  /// Sum of all expense amounts (centavos), regardless of caps.
  final int totalInCents;

  /// Sum of deductible amounts after applying caps (centavos),
  /// including the fixed dependent deduction.
  final int totalDeductibleInCents;

  /// Number of active dependents contributing to the deduction.
  final int dependentCount;

  /// Total fixed deduction from dependents (centavos):
  /// [dependentCount] × per-dependent deduction for [fiscalYear].
  final int dependentDeductionInCents;

  bool get isEmpty => categories.isEmpty && dependentCount == 0;
}
