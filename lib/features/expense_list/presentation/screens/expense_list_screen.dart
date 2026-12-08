import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/expense_list/presentation/providers/expense_list_provider.dart';
import 'package:deduzai/features/expense_list/presentation/widgets/expense_list_tile.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/monthly_checkin_home_card.dart';
import 'package:deduzai/features/notifications/presentation/widgets/notification_permission_banner.dart';
import 'package:deduzai/features/recurring_expenses/presentation/widgets/due_recurring_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ExpenseListScreen extends ConsumerWidget {
  const ExpenseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenseAsync = ref.watch(expenseListProvider);
    final receiptIds = ref.watch(receiptExpenseIdsProvider).value ?? const {};
    final year = DateTime.now().year;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: expenseAsync.when(
          loading: () => Column(
            children: [
              _FiscalHeroHeader(
                year: year,
                totalCents: 0,
                totalCount: 0,
                withReceiptCount: 0,
              ),
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
          error: (e, _) => Column(
            children: [
              _FiscalHeroHeader(
                year: year,
                totalCents: 0,
                totalCount: 0,
                withReceiptCount: 0,
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      'Erro ao carregar gastos: $e',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
          data: (expenses) => _GroupedExpenseList(
            year: year,
            expenses: expenses,
            receiptIds: receiptIds,
          ),
        ),
      ),
    );
  }
}

class _GroupedExpenseList extends StatelessWidget {
  const _GroupedExpenseList({
    required this.year,
    required this.expenses,
    required this.receiptIds,
  });

  final int year;
  final List<Expense> expenses;
  final Set<String> receiptIds;

  @override
  Widget build(BuildContext context) {
    final tokens = context.deduzaiColors;

    // Group by month (expenses are already sorted by date desc)
    final groups = <String, List<Expense>>{};
    for (final expense in expenses) {
      final key = DateFormat('yyyy-MM').format(expense.date);
      groups.putIfAbsent(key, () => []).add(expense);
    }
    final monthKeys = groups.keys.toList();

    final totalCents = expenses.fold<int>(0, (s, e) => s + e.amountInCents);
    final withReceiptCount = expenses
        .where((e) => receiptIds.contains(e.id))
        .length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _FiscalHeroHeader(
            year: year,
            totalCents: totalCents,
            totalCount: expenses.length,
            withReceiptCount: withReceiptCount,
          ),
        ),
        const SliverToBoxAdapter(child: _QuickCaptureBar()),
        const SliverToBoxAdapter(child: MonthlyCheckinHomeCard()),
        const SliverToBoxAdapter(child: DueRecurringBanner()),
        const SliverToBoxAdapter(child: NotificationPermissionBanner()),
        if (expenses.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyLedgerState(),
          )
        else ...[
          for (final monthKey in monthKeys) ...[
            SliverToBoxAdapter(
              child: _MonthSectionHeader(
                monthKey: monthKey,
                expenses: groups[monthKey]!,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.ledgerSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.ledgerBorder),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      children: [
                        for (var i = 0; i < groups[monthKey]!.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: tokens.ledgerDivider,
                              indent: 36,
                            ),
                          ExpenseListTile(
                            expense: groups[monthKey]![i],
                            isGrouped: true,
                            onTap: () => context.push(
                              '/expenses/${groups[monthKey]![i].id}',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.xl)),
        ],
      ],
    );
  }
}

class _FiscalHeroHeader extends StatelessWidget {
  const _FiscalHeroHeader({
    required this.year,
    required this.totalCents,
    required this.totalCount,
    required this.withReceiptCount,
  });

  final int year;
  final int totalCents;
  final int totalCount;
  final int withReceiptCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.deduzaiColors;
    final formatted = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    ).format(totalCents / 100);
    final coverage = totalCount > 0 ? withReceiptCount / totalCount : 0.0;
    final coveragePercent = (coverage * 100).round();

    return Container(
      width: double.infinity,
      color: tokens.heroSurface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar row
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'DeduzAí · Extrato IR',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: tokens.heroOnSurface.withValues(alpha: 0.86),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.heroCardSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.heroCardBorder),
                    ),
                    child: Text(
                      'IRPF $year',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: tokens.heroOnSurface,
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    icon: Icon(
                      Icons.search,
                      color: tokens.heroOnSurface,
                      size: 22,
                    ),
                    tooltip: 'Buscar',
                    onPressed: () => context.push('/search'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Total dedutível acumulado',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: tokens.heroMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatted,
                style: AppTextStyles.amountDisplay.copyWith(
                  color: tokens.heroOnSurface,
                ),
              ),
              const SizedBox(height: 14),
              // Live receipt coverage bar (links to Tax Readiness Audit)
              InkWell(
                onTap: () => context.push('/summary/audit?year=$year'),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.heroCardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.heroCardBorder),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'Comprovantes anexados',
                            style: AppTextStyles.labelMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              color: tokens.heroOnSurface.withValues(
                                alpha: 0.88,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            totalCount > 0
                                ? '$withReceiptCount de $totalCount · '
                                      '$coveragePercent%'
                                : 'Nenhum lançamento',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: tokens.heroOnSurface,
                              fontFeatures: AppTextStyles.tabularFeatures,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: tokens.heroMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: coverage.clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: tokens.heroProgressTrack,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            tokens.heroProgressFill,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCaptureBar extends StatelessWidget {
  const _QuickCaptureBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        14,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 14,
            child: FilledButton.icon(
              onPressed: () => context.push('/camera'),
              icon: const Icon(Icons.document_scanner_outlined, size: 19),
              label: const Text('Fotografar recibo'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 10,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/expenses/new'),
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Manual'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSectionHeader extends StatelessWidget {
  const _MonthSectionHeader({
    required this.monthKey,
    required this.expenses,
  });

  final String monthKey;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateFormat('yyyy-MM').parse(monthKey);
    final monthName = DateFormat('MMMM yyyy', 'pt_BR').format(date);
    final upperMonth = monthName.toUpperCase();
    final subtotal = expenses.fold<int>(0, (s, e) => s + e.amountInCents);
    final formatted = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    ).format(subtotal / 100);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        18,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Text(
            upperMonth,
            style: AppTextStyles.sectionLabel.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            formatted,
            style: AppTextStyles.labelMedium.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: AppTextStyles.tabularFeatures,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLedgerState extends StatelessWidget {
  const _EmptyLedgerState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.deduzaiColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          decoration: BoxDecoration(
            color: tokens.ledgerSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.ledgerBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Nenhum gasto registrado',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Fotografe seu primeiro recibo ou lance manualmente para '
                'começar seu extrato de deduções do IR.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.tonal(
                onPressed: () => context.push('/expenses/new'),
                child: const Text('Registrar primeiro gasto'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
