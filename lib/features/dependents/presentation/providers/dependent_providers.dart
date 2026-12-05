import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reactive list of active (non-deleted) dependents, ordered by name.
final dependentListProvider = StreamProvider<List<Dependent>>(
  (ref) => ref.watch(dependentsDaoProvider).watchAll(),
);

/// Reactive map of all dependents (including soft-deleted) keyed by ID.
///
/// Used for O(1) historical dependent name resolution across list tiles,
/// forms, summaries, and exports.
final allDependentsMapProvider = StreamProvider<Map<String, Dependent>>(
  (ref) => ref
      .watch(dependentsDaoProvider)
      .watchAllIncludingDeleted()
      .map((list) => {for (final d in list) d.id: d}),
);
