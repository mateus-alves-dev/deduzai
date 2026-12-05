import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';

/// Compact prev/next fiscal year picker styled in Extrato Moderno pill form.
class YearSelector extends StatelessWidget {
  const YearSelector({
    required this.year,
    required this.onChanged,
    super.key,
  });

  final int year;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    final tokens = context.deduzaiColors;

    return Center(
      child: Container(
        decoration: BoxDecoration(
          color: tokens.ledgerSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.ledgerBorder),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, size: 20),
              tooltip: 'Ano anterior',
              visualDensity: VisualDensity.compact,
              onPressed: () => onChanged(year - 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '$year',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, size: 20),
              tooltip: 'Próximo ano',
              visualDensity: VisualDensity.compact,
              onPressed: year < currentYear ? () => onChanged(year + 1) : null,
            ),
          ],
        ),
      ),
    );
  }
}
