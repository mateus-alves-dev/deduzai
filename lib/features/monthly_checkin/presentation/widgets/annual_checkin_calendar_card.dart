import 'dart:async';

import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/checkin_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Twelve-month (`Jan`–`Dez`) fiscal calendar grid displayed on the Annual
/// Summary screen.
class AnnualCheckinCalendarCard extends ConsumerWidget {
  const AnnualCheckinCalendarCard({required this.fiscalYear, super.key});

  final int fiscalYear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(annualCheckinOverviewProvider(fiscalYear)).value;
    if (overview == null || overview.months.length < 12) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Calendário de fechamento',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.badgeSuccessBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${overview.upToDateCount}/12 meses em dia',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: tokens.badgeSuccessFg,
                      fontFeatures: AppTextStyles.tabularFeatures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (var row = 0; row < 3; row++) ...[
              if (row > 0) const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (var col = 0; col < 4; col++) ...[
                    if (col > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _MonthCell(
                        fiscalYear: fiscalYear,
                        report: overview.months[row * 4 + col],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.fiscalYear,
    required this.report,
  });

  final int fiscalYear;
  final MonthCheckinReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presentation = checkinStatusPresentation(context, report.status);
    final shortName = checkinMonthShortNames[report.month - 1];
    final fullName = checkinMonthFullNames[report.month - 1];
    final isFuture = report.status.isFuture;

    return Semantics(
      button: !isFuture,
      enabled: !isFuture,
      label: '$fullName $fiscalYear: ${presentation.label}',
      child: Opacity(
        opacity: isFuture ? 0.55 : 1.0,
        child: Material(
          color: presentation.background,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: isFuture
                ? null
                : () => unawaited(
                    context.push(
                      '/checkin?year=$fiscalYear&month=${report.month}',
                    ),
                  ),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    shortName,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: presentation.foreground,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    presentation.icon,
                    size: 18,
                    color: presentation.foreground,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    presentation.shortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: presentation.foreground,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
