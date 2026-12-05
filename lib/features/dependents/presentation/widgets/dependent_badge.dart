import 'package:deduzai/core/domain/models/dependent_label.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Compact badge showing the resolved dependent name on expense and recurring
/// expense list tiles.
///
/// Only mount this widget when `dependentId != null`; Titular expenses omit it.
class DependentBadge extends ConsumerWidget {
  const DependentBadge({required this.dependentId, super.key});

  final String dependentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dependentsMap =
        ref.watch(allDependentsMapProvider).value ?? const {};
    final label = resolveDependentLabel(
      dependentId,
      dependentsMap,
      markDeleted: false,
    );
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.person_outline,
            size: 12,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelMedium.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
