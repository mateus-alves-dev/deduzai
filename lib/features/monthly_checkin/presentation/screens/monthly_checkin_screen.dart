import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/checkin_status_badge.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/recurring_expenses/presentation/widgets/recurring_registration_sheet.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Guided two-minute monthly closing screen reviewing recurring items,
/// month-scoped compliance issues, and monthly deductible totals.
class MonthlyCheckinScreen extends ConsumerWidget {
  const MonthlyCheckinScreen({
    required this.year,
    required this.month,
    super.key,
  });

  final int year;
  final int month;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safeMonth = month.clamp(1, 12);
    // Keep dueRecurringExpensesProvider warm so showRecurringRegistrationSheet
    // has the latest pending rules ready on tap.
    ref.watch(dueRecurringExpensesProvider);

    final reportAsync = ref.watch(
      monthCheckinReportProvider((year: year, month: safeMonth)),
    );
    final overview = ref.watch(annualCheckinOverviewProvider(year)).value;

    return Scaffold(
      appBar: DeduzaiAppBar(
        title: 'Fechamento mensal',
        leading: BackButton(
          onPressed: () {
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              if (router.canPop()) {
                router.pop();
              } else {
                router.go('/expenses');
              }
            } else {
              unawaited(Navigator.of(context).maybePop());
            }
          },
        ),
      ),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Erro ao carregar fechamento: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (report) => _MonthlyCheckinBody(
          report: report,
          upToDateCount: overview?.upToDateCount ?? 0,
          currency: _currency,
          dateFormat: _dateFormat,
        ),
      ),
    );
  }
}

class _MonthlyCheckinBody extends ConsumerWidget {
  const _MonthlyCheckinBody({
    required this.report,
    required this.upToDateCount,
    required this.currency,
    required this.dateFormat,
  });

  final MonthCheckinReport report;
  final int upToDateCount;
  final NumberFormat currency;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controllerState = ref.watch(monthlyCheckinControllerProvider);
    final isSaving = controllerState.isLoading;
    final complianceIssuesCount =
        report.missingReceipts.length +
        report.missingProviderInfo.length +
        report.duplicateGroups.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        _CheckinHeaderCard(
          report: report,
          upToDateCount: upToDateCount,
          dateFormat: dateFormat,
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          stepNumber: '1',
          title: 'Recorrências do mês',
          issueCount: report.pendingRecurring.length,
          passingMessage: 'Nenhuma recorrência pendente neste mês.',
          headerAction: report.pendingRecurring.isNotEmpty
              ? FilledButton.tonalIcon(
                  onPressed: () => showRecurringRegistrationSheet(context),
                  icon: const Icon(Icons.playlist_add_check, size: 18),
                  label: const Text('Registrar'),
                )
              : null,
          children: [
            for (final issue in report.pendingRecurring)
              _PendingRecurringRow(
                issue: issue,
                currency: currency,
                onTap: () => showRecurringRegistrationSheet(context),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          stepNumber: '2',
          title: 'Comprovantes e dados fiscais',
          issueCount: complianceIssuesCount,
          passingMessage: 'Nenhuma pendência neste mês.',
          children: [
            for (final issue in report.missingReceipts)
              _ComplianceRow(
                title: issue.expense.description,
                subtitle:
                    '${dateFormat.format(issue.expense.date)} · '
                    '${_missingReceiptLabel(issue.reason)}',
                amount: currency.format(issue.expense.amountInCents / 100),
                actionLabel: 'Anexar',
                onTap: () => unawaited(
                  context.push('/expenses/${issue.expense.id}/receipt'),
                ),
              ),
            for (final issue in report.missingProviderInfo)
              _ComplianceRow(
                title: issue.expense.description,
                subtitle:
                    '${dateFormat.format(issue.expense.date)} · '
                    '${_missingProviderLabel(issue)}',
                amount: currency.format(issue.expense.amountInCents / 100),
                actionLabel: 'Completar',
                onTap: () => unawaited(
                  context.push('/expenses/${issue.expense.id}'),
                ),
              ),
            for (final group in report.duplicateGroups)
              _DuplicateRow(
                group: group,
                currency: currency,
                dateFormat: dateFormat,
                onTapExpense: (expense) => unawaited(
                  context.push('/expenses/${expense.id}'),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _MonthlySummaryCard(report: report, currency: currency),
        const SizedBox(height: AppSpacing.lg),
        _ActionFooter(report: report, isSaving: isSaving),
      ],
    );
  }

  static String _missingReceiptLabel(MissingReceiptReason reason) =>
      switch (reason) {
        MissingReceiptReason.noReceiptAttached => 'Sem comprovante anexado',
        MissingReceiptReason.fileMissingOnDisk =>
          'Arquivo não encontrado no dispositivo',
      };

  static String _missingProviderLabel(MissingProviderInfoIssue issue) {
    if (issue.missingCnpj && issue.missingBeneficiario) {
      return 'Faltam CNPJ e beneficiário';
    }
    if (issue.missingCnpj) return 'Falta CNPJ';
    return 'Falta beneficiário';
  }
}

class _CheckinHeaderCard extends StatelessWidget {
  const _CheckinHeaderCard({
    required this.report,
    required this.upToDateCount,
    required this.dateFormat,
  });

  final MonthCheckinReport report;
  final int upToDateCount;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final monthName = checkinMonthFullNames[report.month - 1];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.ledgerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$monthName/${report.year}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              CheckinStatusBadge(status: report.status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                '$upToDateCount/12 meses em dia em ${report.year}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
          if (report.completedAt != null && report.status.isClosed) ...[
            const SizedBox(height: 4),
            Text(
              'Concluído em ${dateFormat.format(report.completedAt!)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.stepNumber,
    required this.title,
    required this.issueCount,
    required this.passingMessage,
    required this.children,
    this.headerAction,
  });

  final String stepNumber;
  final String title;
  final int issueCount;
  final String passingMessage;
  final List<Widget> children;
  final Widget? headerAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final isClean = issueCount == 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.ledgerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: isClean
                    ? tokens.badgeSuccessBg
                    : tokens.badgeWarningBg,
                child: isClean
                    ? Icon(Icons.check, size: 14, color: tokens.badgeSuccessFg)
                    : Text(
                        stepNumber,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tokens.badgeWarningFg,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!isClean)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.badgeWarningBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$issueCount',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: tokens.badgeWarningFg,
                      fontFeatures: AppTextStyles.tabularFeatures,
                    ),
                  ),
                ),
            ],
          ),
          if (headerAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            headerAction!,
          ],
          const SizedBox(height: AppSpacing.sm),
          if (isClean)
            Text(
              passingMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            Column(children: children),
        ],
      ),
    );
  }
}

class _PendingRecurringRow extends StatelessWidget {
  const _PendingRecurringRow({
    required this.issue,
    required this.currency,
    required this.onTap,
  });

  final PendingRecurringIssue issue;
  final NumberFormat currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final occ = issue.occurrenceCount;
    final occLabel = occ == 1 ? '1 vencimento' : '$occ vencimentos';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(issue.template.description),
      subtitle: Text(
        '$occLabel · ${currency.format(issue.template.amountInCents / 100)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: TextButton(
        onPressed: onTap,
        child: const Text('Registrar'),
      ),
      onTap: onTap,
    );
  }
}

class _ComplianceRow extends StatelessWidget {
  const _ComplianceRow({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String amount;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '$subtitle · $amount',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: TextButton(
        onPressed: onTap,
        child: Text(actionLabel),
      ),
      onTap: onTap,
    );
  }
}

class _DuplicateRow extends StatelessWidget {
  const _DuplicateRow({
    required this.group,
    required this.currency,
    required this.dateFormat,
    required this.onTapExpense,
  });

  final DuplicateExpenseGroup group;
  final NumberFormat currency;
  final DateFormat dateFormat;
  final ValueChanged<Expense> onTapExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = group.expenses.length;
    final first = group.expenses.first;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('Possível duplicidade ($count lançamentos)'),
      subtitle: Text(
        '${dateFormat.format(group.date)} · ${group.category.label} · '
        '${currency.format(group.amountInCents / 100)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: TextButton(
        onPressed: () => onTapExpense(first),
        child: const Text('Revisar'),
      ),
      onTap: () => onTapExpense(first),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  const _MonthlySummaryCard({
    required this.report,
    required this.currency,
  });

  final MonthCheckinReport report;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;
    final pct = (report.receiptCoverage * 100).round();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.ledgerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  '3',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Resumo do mês',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total dedutível',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                currency.format(report.totalAmountInCents / 100),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Comprovantes anexados',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                report.expenseCount == 0
                    ? '0 gastos'
                    : '${report.withReceiptCount} de ${report.expenseCount} '
                          '· $pct%',
                style: AppTextStyles.labelMedium.copyWith(
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: report.expenseCount == 0
                  ? 0.0
                  : report.receiptCoverage.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionFooter extends ConsumerWidget {
  const _ActionFooter({required this.report, required this.isSaving});

  final MonthCheckinReport report;
  final bool isSaving;

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar o fechamento.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(monthlyCheckinControllerProvider.notifier);

    if (report.status.isFuture) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Este mês ainda não começou. O fechamento ficará disponível '
          'quando o mês iniciar.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (report.status.isClosed) {
      final statusNote = switch (report.status) {
        MonthCheckinStatus.upToDate => 'Mês fechado e em dia para o IR.',
        MonthCheckinStatus.noExpensesConfirmed =>
          'Confirmado sem gastos dedutíveis neste mês.',
        MonthCheckinStatus.closedWithIssues =>
          'Mês fechado com pendências. Resolva os itens acima para '
              'deixá-lo 100% em dia.',
        _ => '',
      };

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            statusNote,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: isSaving
                ? null
                : () => _runAction(
                    context,
                    () => controller.reopenMonth(
                      year: report.year,
                      month: report.month,
                    ),
                    'Mês reaberto.',
                  ),
            icon: const Icon(Icons.lock_open_outlined, size: 18),
            label: const Text('Reabrir mês'),
          ),
        ],
      );
    }

    if (report.canConfirmNoExpenses) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: isSaving
                ? null
                : () => _runAction(
                    context,
                    () => controller.confirmNoExpenses(
                      year: report.year,
                      month: report.month,
                    ),
                    'Mês confirmado sem gastos dedutíveis.',
                  ),
            icon: const Icon(Icons.event_available_outlined, size: 18),
            label: const Text('Não tive gastos dedutíveis neste mês'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: isSaving
                ? null
                : () => unawaited(context.push('/expenses/new')),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Registrar gasto'),
          ),
        ],
      );
    }

    final hasIssues = report.hasIssues;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasIssues) ...[
          Text(
            'Ainda há pendências acima. Você pode fechar agora e resolver '
            'depois — o mês ficará marcado com pendências.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        FilledButton.icon(
          onPressed: isSaving
              ? null
              : () => _runAction(
                  context,
                  () => controller.completeMonth(
                    year: report.year,
                    month: report.month,
                  ),
                  hasIssues
                      ? 'Mês fechado com pendências.'
                      : 'Mês fechado e em dia!',
                ),
          icon: const Icon(Icons.check_circle_outline, size: 18),
          label: Text(hasIssues ? 'Fechar mês mesmo assim' : 'Fechar mês'),
        ),
      ],
    );
  }
}
