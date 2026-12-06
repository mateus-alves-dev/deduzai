import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/category_utils.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_summary_card_sheet.dart';
import 'package:deduzai/features/recurring_expenses/presentation/providers/recurring_expense_providers.dart';
import 'package:deduzai/features/recurring_expenses/presentation/widgets/recurring_registration_sheet.dart';
import 'package:deduzai/features/search/presentation/providers/search_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/widgets/tax_readiness_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Full-screen pre-filing tax readiness audit checklist with one-tap
/// remediation links across all four compliance categories.
class TaxReadinessAuditScreen extends ConsumerWidget {
  const TaxReadinessAuditScreen({
    this.fiscalYear,
    super.key,
  });

  final int? fiscalYear;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedYear = ref.watch(selectedYearProvider);
    final effectiveYear = fiscalYear ?? selectedYear;
    final reportAsync = ref.watch(taxReadinessAuditProvider(effectiveYear));
    // Keep dueRecurringExpensesProvider warm so showRecurringRegistrationSheet
    // has the latest due templates ready on first tap.
    ref.watch(dueRecurringExpensesProvider);

    return Scaffold(
      appBar: const DeduzaiAppBar(title: 'Pronto para o IR?'),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text('Erro ao carregar auditoria: $error'),
          ),
        ),
        data: (report) => _AuditChecklistBody(
          report: report,
          currency: _currency,
          dateFormat: _dateFormat,
          onOpenMissingReceiptsSearch: () {
            ref
                .read(searchNotifierProvider.notifier)
                .applyFilter(
                  SearchFilter(
                    dateFrom: DateTime(effectiveYear),
                    dateTo: DateTime(effectiveYear, 12, 31, 23, 59, 59),
                    receiptFilter: SearchReceiptFilter.withoutReceipt,
                  ),
                );
            unawaited(context.push('/search'));
          },
          onRegisterPendingRecurring: () {
            showRecurringRegistrationSheet(context);
          },
        ),
      ),
    );
  }
}

class _AuditChecklistBody extends StatelessWidget {
  const _AuditChecklistBody({
    required this.report,
    required this.currency,
    required this.dateFormat,
    required this.onOpenMissingReceiptsSearch,
    required this.onRegisterPendingRecurring,
  });

  final TaxReadinessReport report;
  final NumberFormat currency;
  final DateFormat dateFormat;
  final VoidCallback onOpenMissingReceiptsSearch;
  final VoidCallback onRegisterPendingRecurring;

  @override
  Widget build(BuildContext context) {
    final canShareAchievement =
        report.evaluatedExpenseCount > 0 && report.score >= 80;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        _ScoreHeaderCard(
          report: report,
          onShareAchievement: canShareAchievement
              ? () => unawaited(
                  ShareSummaryCardSheet.show(
                    context,
                    fiscalYear: report.fiscalYear,
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        _AuditSectionCard(
          title: 'Comprovantes',
          issueCount: report.missingReceipts.length,
          passingMessage: 'Todos os gastos possuem comprovante acessível.',
          headerAction: report.missingReceipts.isNotEmpty
              ? TextButton.icon(
                  onPressed: onOpenMissingReceiptsSearch,
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Ver na busca'),
                )
              : null,
          children: report.missingReceipts
              .map(
                (issue) => _ExpenseIssueTile(
                  expense: issue.expense,
                  subtitle: _missingReceiptReasonLabel(issue.reason),
                  currency: currency,
                  dateFormat: dateFormat,
                  onTap: () => context.push('/expenses/${issue.expense.id}'),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        _AuditSectionCard(
          title: 'Dados do prestador (Saúde e Educação)',
          issueCount: report.missingProviderInfo.length,
          passingMessage:
              'Todos os gastos de Saúde e Educação têm CNPJ e beneficiário.',
          children: report.missingProviderInfo
              .map(
                (issue) => _ExpenseIssueTile(
                  expense: issue.expense,
                  subtitle: _missingProviderLabel(issue),
                  currency: currency,
                  dateFormat: dateFormat,
                  onTap: () => context.push('/expenses/${issue.expense.id}'),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        _AuditSectionCard(
          title: 'Gastos recorrentes pendentes',
          issueCount: report.pendingRecurring.length,
          passingMessage: 'Nenhuma recorrência pendente neste ano.',
          headerAction: report.pendingRecurring.isNotEmpty
              ? Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onRegisterPendingRecurring,
                      icon: const Icon(Icons.playlist_add_check, size: 18),
                      label: const Text('Registrar pendentes'),
                    ),
                    TextButton(
                      onPressed: () => context.push('/recurring'),
                      child: const Text('Gerenciar recorrências'),
                    ),
                  ],
                )
              : null,
          children: report.pendingRecurring
              .map(
                (issue) => _PendingRecurringTile(
                  issue: issue,
                  currency: currency,
                  onTap: () => context.push('/recurring/${issue.template.id}'),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        _AuditSectionCard(
          title: 'Possíveis duplicidades',
          issueCount: report.duplicateGroups.length,
          passingMessage: 'Nenhuma possível duplicidade encontrada.',
          children: report.duplicateGroups
              .map(
                (group) => _DuplicateGroupTile(
                  group: group,
                  currency: currency,
                  dateFormat: dateFormat,
                  onTapExpense: (expense) =>
                      context.push('/expenses/${expense.id}'),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  static String _missingReceiptReasonLabel(MissingReceiptReason reason) =>
      switch (reason) {
        MissingReceiptReason.noReceiptAttached => 'Sem comprovante anexado',
        MissingReceiptReason.fileMissingOnDisk =>
          'Arquivo não encontrado no dispositivo',
      };

  static String _missingProviderLabel(MissingProviderInfoIssue issue) {
    if (issue.missingCnpj && issue.missingBeneficiario) {
      return 'Faltam CNPJ e beneficiário';
    }
    if (issue.missingCnpj) {
      return 'Falta CNPJ';
    }
    return 'Falta beneficiário';
  }
}

class _ScoreHeaderCard extends StatelessWidget {
  const _ScoreHeaderCard({
    required this.report,
    this.onShareAchievement,
  });

  final TaxReadinessReport report;
  final VoidCallback? onShareAchievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = taxReadinessStatusFor(report);
    final statusColor = report.isEmpty
        ? theme.colorScheme.outline
        : status.color;
    final statusLabel = report.isEmpty
        ? 'Sem gastos registrados'
        : status.label;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  report.isEmpty ? Icons.info_outline : status.icon,
                  color: statusColor,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ano-calendário ${report.fiscalYear}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        statusLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${report.score}%',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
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
                color: statusColor,
                backgroundColor: statusColor.withValues(alpha: 0.16),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _summarySubtitle(report),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (onShareAchievement != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonalIcon(
                onPressed: onShareAchievement,
                icon: const Icon(Icons.share_outlined, size: 18),
                label: const Text('Compartilhar conquista'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _summarySubtitle(TaxReadinessReport report) {
    if (report.isEmpty) {
      return 'Nenhum gasto ou recorrência pendente em ${report.fiscalYear}.';
    }
    final expensesLabel = report.evaluatedExpenseCount == 1
        ? '1 gasto avaliado'
        : '${report.evaluatedExpenseCount} gastos avaliados';
    final issuesLabel = report.totalIssues == 1
        ? '1 pendência'
        : '${report.totalIssues} pendências';
    return '$expensesLabel · $issuesLabel';
  }
}

class _AuditSectionCard extends StatelessWidget {
  const _AuditSectionCard({
    required this.title,
    required this.issueCount,
    required this.passingMessage,
    required this.children,
    this.headerAction,
  });

  final String title;
  final int issueCount;
  final String passingMessage;
  final List<Widget> children;
  final Widget? headerAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPassing = issueCount == 0;
    final badgeColor = isPassing ? AppColors.success : AppColors.warning;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPassing ? Icons.check_circle : Icons.error_outline,
                  color: badgeColor,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isPassing ? 'OK' : '$issueCount',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (isPassing) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                passingMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              if (headerAction != null) ...[
                const SizedBox(height: AppSpacing.sm),
                headerAction!,
              ],
              const SizedBox(height: AppSpacing.xs),
              const Divider(height: 1),
              ...children,
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpenseIssueTile extends StatelessWidget {
  const _ExpenseIssueTile({
    required this.expense,
    required this.subtitle,
    required this.currency,
    required this.dateFormat,
    required this.onTap,
  });

  final Expense expense;
  final String subtitle;
  final NumberFormat currency;
  final DateFormat dateFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = _parseCategory(expense.category);
    final title = expense.description.trim().isNotEmpty
        ? expense.description
        : category.label;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colorForCategory(category).withValues(alpha: 0.14),
        child: Icon(
          iconForCategory(category),
          color: colorForCategory(category),
          size: 20,
        ),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${dateFormat.format(expense.date)} · '
        '${currency.format(expense.amountInCents / 100)}\n$subtitle',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _PendingRecurringTile extends StatelessWidget {
  const _PendingRecurringTile({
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
    final category = _parseCategory(issue.template.category);
    final title = issue.template.description.trim().isNotEmpty
        ? issue.template.description
        : category.label;
    final countLabel = issue.occurrenceCount == 1
        ? '1 ocorrência pendente'
        : '${issue.occurrenceCount} ocorrências pendentes';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: colorForCategory(category).withValues(alpha: 0.14),
        child: Icon(
          Icons.repeat,
          color: colorForCategory(category),
          size: 20,
        ),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${category.label} · '
        '${currency.format(issue.template.amountInCents / 100)} · $countLabel',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _DuplicateGroupTile extends StatelessWidget {
  const _DuplicateGroupTile({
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

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${dateFormat.format(group.date)} · ${group.category.label} · '
            '${currency.format(group.amountInCents / 100)} '
            '(${group.expenses.length} lançamentos)',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          ...group.expenses.map((expense) {
            final title = expense.description.trim().isNotEmpty
                ? expense.description
                : group.category.label;
            final timeStr = DateFormat('HH:mm').format(expense.date);
            final subtitle =
                expense.beneficiario != null &&
                    expense.beneficiario!.trim().isNotEmpty
                ? '${expense.beneficiario} · $timeStr'
                : 'Registrado às $timeStr';
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: AppSpacing.sm),
              title: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(subtitle),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => onTapExpense(expense),
            );
          }),
        ],
      ),
    );
  }
}

DeductionCategory _parseCategory(String raw) {
  return DeductionCategory.values.firstWhere(
    (c) => c.name == raw,
    orElse: () => DeductionCategory.saude,
  );
}
