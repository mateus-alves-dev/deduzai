import 'dart:async';

import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/checkin_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Compact contextual check-in card rendered on the expenses Home screen.
///
/// Surfaces at most one actionable month (prior unclosed month first, else
/// current month during the closing window or with compliance issues) and
/// collapses to a calm progress pill otherwise.
class MonthlyCheckinHomeCard extends ConsumerWidget {
  const MonthlyCheckinHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeCheckinStateProvider).value;
    if (homeState == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final actionable = homeState.actionableMonth;

    if (actionable == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: InkWell(
          onTap: () => context.go('/summary'),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: tokens.ledgerSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.ledgerBorder),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: tokens.badgeSuccessFg,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${homeState.upToDateCount}/12 meses em dia',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFeatures: AppTextStyles.tabularFeatures,
                    ),
                  ),
                ),
                Text(
                  'Ver calendário',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final monthName = checkinMonthFullNames[actionable.month - 1];
    final hasIssues = actionable.hasIssues;
    final accent =
        hasIssues ? tokens.badgeWarningFg : theme.colorScheme.primary;
    final iconBg = hasIssues
        ? tokens.badgeWarningBg
        : theme.colorScheme.primaryContainer;
    final icon = hasIssues
        ? Icons.pending_actions_outlined
        : Icons.calendar_today_outlined;

    final title = hasIssues
        ? 'Revisar $monthName/${actionable.year}'
        : 'Fechar $monthName/${actionable.year}';

    final detailPrefix = hasIssues
        ? '${actionable.totalIssues} '
              '${actionable.totalIssues == 1 ? 'pendência' : 'pendências'}'
        : actionable.expenseCount == 0
        ? 'Sem gastos lançados'
        : '${actionable.expenseCount} '
              '${actionable.expenseCount == 1 ? 'gasto' : 'gastos'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Material(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => unawaited(
            context.push(
              '/checkin?year=${actionable.year}&month=${actionable.month}',
            ),
          ),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.ledgerBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$detailPrefix · '
                        '${homeState.upToDateCount}/12 meses em dia',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTextStyles.tabularFeatures,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Fechar',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
