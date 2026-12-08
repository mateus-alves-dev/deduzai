import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Compact pill displaying the accountant's review status on an expense tile.
///
/// Renders nothing when the taxpayer is not linked to an accountant, avoiding
/// both visual clutter and unnecessary review queries.
class ExpenseReviewBadge extends ConsumerWidget {
  const ExpenseReviewBadge({required this.expenseId, super.key});

  final String expenseId;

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
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final style = _resolveStyle(review, theme, tokens);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: style.bgColor,
        borderRadius: BorderRadius.circular(5),
        border: style.borderColor == null
            ? null
            : Border.all(color: style.borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.fgColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              style.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelMedium.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: style.fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _ReviewBadgeStyle _resolveStyle(
    ExpenseReview? review,
    ThemeData theme,
    DeduzaiThemeExtension tokens,
  ) {
    if (review == null || review.status == ExpenseReviewStatus.pending) {
      return _ReviewBadgeStyle(
        label: ExpenseReviewStatus.pending.label,
        icon: Icons.schedule_outlined,
        bgColor: theme.colorScheme.surfaceContainer,
        fgColor: theme.colorScheme.onSurfaceVariant,
        borderColor: tokens.ledgerBorder,
      );
    }

    if (review.isApproved) {
      return _ReviewBadgeStyle(
        label: ExpenseReviewStatus.approved.label,
        icon: Icons.check_circle_outline,
        bgColor: tokens.badgeSuccessBg,
        fgColor: tokens.badgeSuccessFg,
      );
    }

    if (review.isResubmitted) {
      return _ReviewBadgeStyle(
        label: review.displayLabel,
        icon: Icons.refresh_rounded,
        bgColor: theme.colorScheme.secondaryContainer,
        fgColor: theme.colorScheme.onSecondaryContainer,
      );
    }

    return _ReviewBadgeStyle(
      label: ExpenseReviewStatus.needsFix.label,
      icon: Icons.warning_amber_rounded,
      bgColor: tokens.badgeWarningBg,
      fgColor: tokens.badgeWarningFg,
    );
  }
}

class _ReviewBadgeStyle {
  const _ReviewBadgeStyle({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final Color? borderColor;
}
