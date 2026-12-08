import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:flutter/material.dart';

typedef CheckinStatusPresentation = ({
  Color foreground,
  Color background,
  String label,
  String shortLabel,
  IconData icon,
});

const List<String> checkinMonthFullNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

const List<String> checkinMonthShortNames = [
  'Jan',
  'Fev',
  'Mar',
  'Abr',
  'Mai',
  'Jun',
  'Jul',
  'Ago',
  'Set',
  'Out',
  'Nov',
  'Dez',
];

/// Returns accessible color, background, icon, and label semantics for
/// [status].
CheckinStatusPresentation checkinStatusPresentation(
  BuildContext context,
  MonthCheckinStatus status,
) {
  final theme = Theme.of(context);
  final tokens = context.deduzaiColors;

  return switch (status) {
    MonthCheckinStatus.upToDate => (
      foreground: tokens.badgeSuccessFg,
      background: tokens.badgeSuccessBg,
      label: 'Em dia',
      shortLabel: 'Em dia',
      icon: Icons.check_circle_outline,
    ),
    MonthCheckinStatus.noExpensesConfirmed => (
      foreground: tokens.badgeSuccessFg,
      background: tokens.badgeSuccessBg,
      label: 'Sem gastos',
      shortLabel: 'Sem gastos',
      icon: Icons.event_available_outlined,
    ),
    MonthCheckinStatus.closedWithIssues => (
      foreground: tokens.badgeWarningFg,
      background: tokens.badgeWarningBg,
      label: 'Fechado com pendências',
      shortLabel: 'Pendência',
      icon: Icons.warning_amber_rounded,
    ),
    MonthCheckinStatus.needsReview => (
      foreground: tokens.badgeWarningFg,
      background: tokens.badgeWarningBg,
      label: 'Pendências',
      shortLabel: 'Revisar',
      icon: Icons.pending_actions_outlined,
    ),
    MonthCheckinStatus.open => (
      foreground: theme.colorScheme.onSurfaceVariant,
      background: theme.colorScheme.surfaceContainerHighest,
      label: 'Aberto',
      shortLabel: 'Aberto',
      icon: Icons.radio_button_unchecked,
    ),
    MonthCheckinStatus.future => (
      foreground: theme.colorScheme.outline,
      background: theme.colorScheme.surfaceContainerLow,
      label: 'Futuro',
      shortLabel: 'Futuro',
      icon: Icons.schedule_outlined,
    ),
  };
}

class CheckinStatusBadge extends StatelessWidget {
  const CheckinStatusBadge({required this.status, super.key});

  final MonthCheckinStatus status;

  @override
  Widget build(BuildContext context) {
    final presentation = checkinStatusPresentation(context, status);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: presentation.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(presentation.icon, size: 15, color: presentation.foreground),
          const SizedBox(width: 5),
          Text(
            presentation.label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: presentation.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
