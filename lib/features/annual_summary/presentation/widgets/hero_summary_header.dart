import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HeroSummaryHeader extends StatelessWidget {
  const HeroSummaryHeader({
    required this.summary,
    required this.currency,
    super.key,
  });

  final AnnualSummary summary;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final tokens = context.deduzaiColors;
    final totalExpenses =
        summary.categories.fold(0, (sum, c) => sum + c.count);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.heroSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.heroCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total dedutível',
            style: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w500,
              color: tokens.heroMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            currency.format(summary.totalDeductibleInCents / 100),
            style: AppTextStyles.amountDisplay.copyWith(
              color: tokens.heroOnSurface,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.heroCardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.heroCardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total registrado',
                        style: AppTextStyles.labelMedium.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: tokens.heroMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currency.format(summary.totalInCents / 100),
                        style: AppTextStyles.amountRow.copyWith(
                          color: tokens.heroOnSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: tokens.heroCardBorder,
                ),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 16,
                      color: tokens.heroProgressFill,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$totalExpenses '
                      'gasto${totalExpenses != 1 ? 's' : ''} '
                      'registrado${totalExpenses != 1 ? 's' : ''}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: tokens.heroOnSurface.withValues(alpha: 0.9),
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
