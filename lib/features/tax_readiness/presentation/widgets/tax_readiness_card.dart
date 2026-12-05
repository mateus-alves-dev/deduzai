import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Semantic status presentation derived from a [TaxReadinessReport].
typedef TaxReadinessStatus = ({Color color, String label, IconData icon});

/// Returns the semantic status color, label, and icon for [report].
TaxReadinessStatus taxReadinessStatusFor(TaxReadinessReport report) {
  if (report.isReady || (report.score == 100 && !report.hasIssues)) {
    return (
      color: AppColors.success,
      label: 'Tudo pronto para o IR',
      icon: Icons.verified_outlined,
    );
  }
  if (report.score >= 70) {
    return (
      color: AppColors.warning,
      label: 'Quase pronto',
      icon: Icons.pending_actions_outlined,
    );
  }
  return (
    color: AppColors.error,
    label: 'Atenção necessária',
    icon: Icons.warning_amber_rounded,
  );
}

/// Summary card ("Pronto para o IR?") rendered in `AnnualSummaryScreen`.
///
/// Displays the readiness percentage, visual progress indicator, status badge,
/// issue breakdown counts, and an entry point to `/summary/audit`.
class TaxReadinessCard extends ConsumerWidget {
  const TaxReadinessCard({
    required this.fiscalYear,
    super.key,
  });

  final int fiscalYear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(taxReadinessAuditProvider(fiscalYear)).value;
    if (report == null || report.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final status = taxReadinessStatusFor(report);
    final issueTags = _buildIssueTags(report);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/summary/audit?year=$fiscalYear'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(status.icon, color: status.color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Pronto para o IR?',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${report.score}%',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: status.color,
                      fontWeight: FontWeight.bold,
                      fontFeatures: AppTextStyles.tabularFeatures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: report.score / 100,
                  minHeight: 8,
                  color: status.color,
                  backgroundColor: status.color.withValues(alpha: 0.16),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: status.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    report.hasIssues
                        ? _issueCountLabel(report.totalIssues)
                        : '0 pendências',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (issueTags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: issueTags
                      .map(
                        (tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tag,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    report.hasIssues ? 'Ver pendências' : 'Ver checklist',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _issueCountLabel(int count) =>
      count == 1 ? '1 pendência' : '$count pendências';

  static List<String> _buildIssueTags(TaxReadinessReport report) {
    final tags = <String>[];
    if (report.missingReceipts.isNotEmpty) {
      final n = report.missingReceipts.length;
      tags.add(n == 1 ? '1 sem comprovante' : '$n sem comprovante');
    }
    if (report.missingProviderInfo.isNotEmpty) {
      final n = report.missingProviderInfo.length;
      tags.add(
        n == 1 ? '1 sem CNPJ/beneficiário' : '$n sem CNPJ/beneficiário',
      );
    }
    if (report.pendingRecurring.isNotEmpty) {
      final n = report.pendingRecurring.length;
      tags.add(
        n == 1 ? '1 recorrência pendente' : '$n recorrências pendentes',
      );
    }
    if (report.duplicateGroups.isNotEmpty) {
      final n = report.duplicateGroups.length;
      tags.add(
        n == 1 ? '1 possível duplicidade' : '$n possíveis duplicidades',
      );
    }
    return tags;
  }
}
