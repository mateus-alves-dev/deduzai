import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/category_utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CategorySummaryCard extends StatelessWidget {
  const CategorySummaryCard({required this.summary, super.key});

  final CategorySummary summary;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasCap = summary.capInCents != null;
    final capExceeded = summary.surplusInCents != null;
    final isPgbl = summary.category == DeductionCategory.previdenciaPrivada;
    final categoryColor = colorForCategory(summary.category);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 4, color: categoryColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          iconForCategory(summary.category),
                          color: categoryColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            summary.category.label,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${summary.count} '
                          'gasto${summary.count != 1 ? 's' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _AmountRow(
                      label: 'Total registrado',
                      amountInCents: summary.totalInCents,
                      currency: _currency,
                    ),
                    const SizedBox(height: 4),
                    _AmountRow(
                      label: 'Dedutível',
                      amountInCents: summary.deductibleInCents,
                      currency: _currency,
                      bold: true,
                      color: capExceeded ? theme.colorScheme.primary : null,
                    ),
                    if (hasCap) ...[
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(
                        value: summary.capInCents! > 0
                            ? (summary.totalInCents / summary.capInCents!)
                                  .clamp(0.0, 1.0)
                            : 1.0,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: capExceeded
                            ? theme.colorScheme.error
                            : categoryColor,
                        borderRadius: BorderRadius.circular(4),
                        minHeight: 6,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currency.format(summary.totalInCents / 100),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          Text(
                            'Teto: '
                            '${_currency.format(summary.capInCents! / 100)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (capExceeded) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Teto atingido — excedente de '
                          '${_currency.format(summary.surplusInCents! / 100)}'
                          ' não dedutível',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                    if (isPgbl && !hasCap) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Informe sua renda bruta anual no simulador '
                                'para calcular o teto de 12% do PGBL.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (isPgbl) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Dedução PGBL (até 12% da renda bruta tributável) '
                        'exige contribuição à previdência oficial (INSS/RPPS).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amountInCents,
    required this.currency,
    this.bold = false,
    this.color,
  });

  final String label;
  final int amountInCents;
  final NumberFormat currency;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: bold ? FontWeight.bold : null,
      color: color,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(currency.format(amountInCents / 100), style: style),
      ],
    );
  }
}
