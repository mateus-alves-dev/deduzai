import 'dart:async';

import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/annual_summary/data/dossier_export_service.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/export_controller.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/annual_export_sheet.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/category_breakdown_bar.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/category_summary_card.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_button.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_format_sheet.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/hero_summary_header.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/refund_simulation_card.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/year_selector.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependents_section.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_summary_card_sheet.dart';
import 'package:deduzai/features/monthly_checkin/presentation/widgets/annual_checkin_calendar_card.dart';
import 'package:deduzai/features/monthly_summary/presentation/screens/monthly_summary_screen.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:deduzai/features/tax_readiness/presentation/widgets/tax_readiness_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class AnnualSummaryScreen extends ConsumerStatefulWidget {
  const AnnualSummaryScreen({super.key});

  @override
  ConsumerState<AnnualSummaryScreen> createState() =>
      _AnnualSummaryScreenState();
}

class _AnnualSummaryScreenState extends ConsumerState<AnnualSummaryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recordSummaryAccess(ref.read(selectedYearProvider));
    });
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  void _onTabChanged() {
    final tab = _tabController.index;
    if (tab != _activeTab) setState(() => _activeTab = tab);
  }

  void _recordSummaryAccess(int year) {
    unawaited(
      ref
          .read(appSettingsDaoProvider)
          .setValue(
            AppSettingsKeys.summaryLastAccessedYear,
            year.toString(),
          ),
    );
  }

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  @override
  Widget build(BuildContext context) {
    final year = ref.watch(selectedYearProvider);
    final summaryAsync = ref.watch(annualSummaryProvider(year));
    final activeExport = ref.watch(exportControllerProvider);
    final exportSummary = summaryAsync.asData?.value;

    return Scaffold(
      appBar: DeduzaiAppBar(
        title: 'Resumo',
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Anual'),
            Tab(text: 'Mensal'),
          ],
        ),
        actions:
            _activeTab == 0 && exportSummary != null && !exportSummary.isEmpty
            ? [
                IconButton(
                  tooltip: 'Compartilhar resumo',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => unawaited(
                    ShareSummaryCardSheet.show(
                      context,
                      fiscalYear: exportSummary.fiscalYear,
                    ),
                  ),
                ),
                ExportIconButton(
                  tooltip: 'Exportar',
                  loading: activeExport == ExportScope.annual,
                  onPressed: activeExport == null
                      ? (origin) => _exportAnnual(exportSummary, origin)
                      : null,
                ),
              ]
            : null,
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── Tab 0: Anual ──────────────────────────────────────────────────
          Column(
            children: [
              const SizedBox(height: 8),
              YearSelector(
                year: year,
                onChanged: (y) {
                  ref.read(selectedYearProvider.notifier).select(y);
                  _recordSummaryAccess(y);
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: summaryAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text('Erro ao carregar resumo: $e'),
                  ),
                  data: (summary) => summary.isEmpty
                      ? _EmptyState(year: year)
                      : _SummaryBody(summary: summary, currency: _currency),
                ),
              ),
            ],
          ),
          // ── Tab 1: Mensal ─────────────────────────────────────────────────
          const MonthlySummaryScreen(),
        ],
      ),
    );
  }

  Future<void> _exportAnnual(AnnualSummary summary, Rect origin) async {
    final selection = await AnnualExportSheet.show(context);
    if (!mounted || selection == null) return;
    await ref
        .read(exportControllerProvider.notifier)
        .run(
          context: context,
          scope: ExportScope.annual,
          format: selection.format,
          shareOrigin: origin,
          generate: () => _generateExport(summary, selection),
        );
  }

  Future<ShareableExport> _generateExport(
    AnnualSummary summary,
    AnnualExportSelection selection,
  ) async {
    final service = ref.read(exportServiceProvider);
    final dossierService = selection.format == ExportFormat.dossier
        ? ref.read(dossierExportServiceProvider)
        : null;
    // The visible summary already contains the expenses used for its totals.
    final expenses = [
      for (final category in summary.categories) ...category.expenses,
    ]..sort((a, b) => b.date.compareTo(a.date));
    final dependents = await ref
        .read(dependentsDaoProvider)
        .getAllIncludingDeleted();
    final dependentsById = {
      for (final dependent in dependents) dependent.id: dependent,
    };

    switch (selection.format) {
      case ExportFormat.dossier:
        final result = await dossierService!.generateDossier(
          summary,
          expenses,
          options: selection.options,
          dependentsById: dependentsById,
        );
        final count = result.missingReceipts.length;
        final warning = switch (count) {
          0 => null,
          1 =>
            'Dossiê gerado, mas 1 comprovante não foi encontrado '
                'no dispositivo.',
          _ =>
            'Dossiê gerado, mas $count comprovantes não foram encontrados '
                'no dispositivo.',
        };
        return (file: result.zipFile, warning: warning);
      case ExportFormat.pdf:
        final file = await service.generatePdf(
          summary,
          expenses,
          options: selection.options,
          dependentsById: dependentsById,
        );
        return (file: file, warning: null);
      case ExportFormat.csv:
        final file = await service.generateCsv(
          expenses,
          summary.fiscalYear,
          dependentsById: dependentsById,
        );
        return (file: file, warning: null);
    }
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────

class _SummaryBody extends StatelessWidget {
  const _SummaryBody({
    required this.summary,
    required this.currency,
  });

  final AnnualSummary summary;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cappedCategories = summary.categories
        .where((c) => c.surplusInCents != null)
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        HeroSummaryHeader(summary: summary, currency: currency),
        TaxReadinessCard(fiscalYear: summary.fiscalYear),
        AnnualCheckinCalendarCard(fiscalYear: summary.fiscalYear),
        DependentsSection(fiscalYear: summary.fiscalYear),
        RefundSimulationCard(summary: summary),
        CategoryBreakdownBar(summary: summary),
        if (cappedCategories.isNotEmpty)
          _CapWarningBanner(
            summaries: cappedCategories,
            currency: currency,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            'Categorias',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ),
        ...summary.categories.map((c) => CategorySummaryCard(summary: c)),
      ],
    );
  }
}

class _CapWarningBanner extends StatelessWidget {
  const _CapWarningBanner({
    required this.summaries,
    required this.currency,
  });

  final List<CategorySummary> summaries;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalSurplus = summaries.fold(
      0,
      (sum, s) => sum + (s.surplusInCents ?? 0),
    );
    final categoryLabels = summaries.map((s) => s.category.label).join(', ');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: theme.colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Você ultrapassou o teto de dedução em $categoryLabels. '
              'O excedente de ${currency.format(totalSurplus / 100)} '
              'não será dedutível.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends ConsumerWidget {
  const _EmptyState({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hasPendingRecurring =
        ref
            .watch(taxReadinessAuditProvider(year))
            .value
            ?.pendingRecurring
            .isNotEmpty ??
        false;

    final emptyBody = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bar_chart_outlined,
            size: 64,
            color: theme.colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhum gasto registrado em $year.',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Registrar primeiro gasto'),
            onPressed: () => context.push('/expenses/new'),
          ),
        ],
      ),
    );

    final canCheckinYear = year <= DateTime.now().year;
    if (!hasPendingRecurring && !canCheckinYear) {
      return emptyBody;
    }

    return CustomScrollView(
      slivers: [
        if (hasPendingRecurring)
          SliverToBoxAdapter(child: TaxReadinessCard(fiscalYear: year)),
        if (canCheckinYear)
          SliverToBoxAdapter(
            child: AnnualCheckinCalendarCard(fiscalYear: year),
          ),
        SliverFillRemaining(hasScrollBody: false, child: emptyBody),
      ],
    );
  }
}
