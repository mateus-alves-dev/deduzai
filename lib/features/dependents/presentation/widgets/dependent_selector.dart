import 'package:deduzai/core/domain/models/dependent_label.dart';
import 'package:deduzai/core/domain/models/relationship.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reusable dropdown selector for attributing an expense or recurring template
/// to `"Titular"` (`null`) or a registered dependent.
///
/// Hides itself (`SizedBox.shrink()`) when there are no active dependents and
/// [selectedDependentId] is `null`. When editing a historical record linked to
/// a soft-deleted dependent, preserves that option labeled
/// `"<Nome> (removido)"` (or `"Dependente removido"` if orphaned).
class DependentSelector extends ConsumerWidget {
  const DependentSelector({
    required this.selectedDependentId,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final String? selectedDependentId;
  final ValueChanged<String?> onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeDependents =
        ref.watch(dependentListProvider).value ?? const [];
    final allDependentsMap =
        ref.watch(allDependentsMapProvider).value ?? const {};

    if (activeDependents.isEmpty && selectedDependentId == null) {
      return const SizedBox.shrink();
    }

    final items = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        child: Text(titularLabel),
      ),
      ...activeDependents.map(
        (d) => DropdownMenuItem<String?>(
          value: d.id,
          child: Text(
            '${d.name} (${Relationship.fromValue(d.relationship).label})',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];

    final selectedIsActive =
        selectedDependentId != null &&
        activeDependents.any((d) => d.id == selectedDependentId);

    if (selectedDependentId != null && !selectedIsActive) {
      final deletedLabel = resolveDependentLabel(
        selectedDependentId,
        allDependentsMap,
      );
      items.add(
        DropdownMenuItem<String?>(
          value: selectedDependentId,
          child: Text(
            deletedLabel,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    return Padding(
      padding: padding,
      child: DropdownButtonFormField<String?>(
        key: ValueKey(selectedDependentId),
        initialValue: selectedDependentId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Para quem é este gasto?',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.person_outline),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}
