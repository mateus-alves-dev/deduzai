import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/core/theme/category_utils.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/expense_review_badge.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_badge.dart';
import 'package:deduzai/features/expense_list/presentation/providers/expense_list_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ExpenseListTile extends ConsumerWidget {
  const ExpenseListTile({
    required this.expense,
    required this.onTap,
    this.isGrouped = false,
    super.key,
  });

  final Expense expense;
  final VoidCallback onTap;

  /// When true, renders as a flat hairline-separated ledger row inside a
  /// grouped container. When false, wraps itself in a standalone bordered tile.
  final bool isGrouped;

  static const _ptMonths = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];

  static String _formatShortDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${_ptMonths[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = DeductionCategory.values.byName(expense.category);
    final categoryColor = colorForCategory(category);
    final amount = expense.amountInCents / 100;
    final formatted = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    ).format(amount);
    final shortDate = _formatShortDate(expense.date);
    final hasBeneficiario = expense.beneficiario?.isNotEmpty ?? false;
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;

    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            // Leading category indicator dot
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: categoryColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            // Middle: description + metadata + verification badge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.description.isNotEmpty
                        ? expense.description
                        : category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (hasBeneficiario) ...[
                    const SizedBox(height: 1),
                    Text(
                      expense.beneficiario!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w400,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${category.label} · $shortDate',
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w400,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      _ReceiptBadge(expenseId: expense.id),
                      if (expense.dependentId != null)
                        DependentBadge(dependentId: expense.dependentId!),
                      ExpenseReviewBadge(expenseId: expense.id),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Trailing: tabular currency amount
            Text(
              formatted,
              style: AppTextStyles.amountRow.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );

    if (isGrouped) return row;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.ledgerSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.ledgerBorder),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: row,
        ),
      ),
    );
  }
}

class _ReceiptBadge extends ConsumerWidget {
  const _ReceiptBadge({required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasReceipt =
        ref.watch(expenseHasReceiptProvider(expenseId)).value ?? false;
    final tokens = context.deduzaiColors;

    final bgColor = hasReceipt ? tokens.badgeSuccessBg : tokens.badgeWarningBg;
    final fgColor = hasReceipt ? tokens.badgeSuccessFg : tokens.badgeWarningFg;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (hasReceipt) {
          unawaited(context.push('/expenses/$expenseId/receipt'));
        } else {
          unawaited(
            showModalBottomSheet<void>(
              context: context,
              builder: (_) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: ListTile(
                    leading: const Icon(Icons.add_a_photo_outlined),
                    title: const Text('Adicionar comprovante agora'),
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(context.push('/expenses/$expenseId/receipt'));
                    },
                  ),
                ),
              ),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          hasReceipt ? 'Recibo OK' : 'Sem recibo',
          style: AppTextStyles.labelMedium.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: fgColor,
          ),
        ),
      ),
    );
  }
}
