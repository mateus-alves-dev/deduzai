import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Actionable banner displayed in the expense form when an active accountant
/// flags the expense for adjustment (`needs_fix`) or after local resubmission.
class ExpenseAdjustmentBanner extends ConsumerWidget {
  const ExpenseAdjustmentBanner({
    required this.expenseId,
    required this.onApplySuggestedCategory,
    super.key,
  });

  final String expenseId;
  final ValueChanged<DeductionCategory> onApplySuggestedCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linkAsync = shouldWatchAccountantLinkState(context)
        ? ref.watch(accountantLinkStateProvider)
        : const AsyncData(AccountantLinkInfo());
    if (linkAsync.hasError || !(linkAsync.value?.isLinked ?? false)) {
      return const SizedBox.shrink();
    }

    final reviewAsync = ref.watch(expenseReviewByIdProvider(expenseId));
    if (reviewAsync.hasError) {
      return const SizedBox.shrink();
    }
    final review = reviewAsync.value;
    if (review == null) {
      return const SizedBox.shrink();
    }

    if (review.isResubmitted) {
      return _buildResubmittedBanner(context);
    }

    if (!review.needsFix) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final note = review.note?.trim();
    final suggested = review.suggestedCategory;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.badgeWarningBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: tokens.badgeWarningFg.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: tokens.badgeWarningFg,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Precisa de ajuste',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: tokens.badgeWarningFg,
                    ),
                  ),
                ),
              ],
            ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                note,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
            if (suggested != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonal(
                onPressed: () => onApplySuggestedCategory(suggested),
                child: Text('Aplicar categoria: ${suggested.label}'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResubmittedBanner(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.ledgerBorder),
        ),
        child: Row(
          children: [
            Icon(
              Icons.refresh_rounded,
              size: 20,
              color: theme.colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reenviado para revisão',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Alterações salvas. Aguardando nova revisão do contador.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
