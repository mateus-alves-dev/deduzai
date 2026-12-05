import 'package:deduzai/core/database/app_database.dart';

/// Label for expenses attributed to the primary taxpayer
/// (`dependentId == null`).
const titularLabel = 'Titular';

/// Fallback label when a linked dependent cannot be resolved in the database.
const removedDependentFallbackLabel = 'Dependente removido';

/// Formats the display label for an expense's attribution.
///
/// - When [dependentId] is `null`, returns `'Titular'`.
/// - When [dependent] is non-null and active (`deletedAt == null`), returns
///   `dependent.name`.
/// - When [dependent] is non-null and soft-deleted (`deletedAt != null`),
///   returns `'${dependent.name} (removido)'` if [markDeleted] is true,
///   otherwise `dependent.name`.
/// - When [dependentId] is non-null and [dependent] is `null` (defensive
///   fallback for an orphaned ID), returns `'Dependente removido'`.
String dependentDisplayLabel(
  String? dependentId,
  Dependent? dependent, {
  bool markDeleted = true,
}) {
  if (dependentId == null) return titularLabel;
  if (dependent == null) return removedDependentFallbackLabel;
  if (dependent.deletedAt != null && markDeleted) {
    return '${dependent.name} (removido)';
  }
  return dependent.name;
}

/// Convenience helper resolving [dependentId] against a [dependentsById] map.
String resolveDependentLabel(
  String? dependentId,
  Map<String, Dependent> dependentsById, {
  bool markDeleted = true,
}) => dependentDisplayLabel(
  dependentId,
  dependentId != null ? dependentsById[dependentId] : null,
  markDeleted: markDeleted,
);
