import 'dart:async';

import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/features/annual_summary/domain/refund_simulation_service.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class RefundSimulationCard extends ConsumerStatefulWidget {
  const RefundSimulationCard({
    required this.summary,
    super.key,
  });

  final AnnualSummary summary;

  @override
  ConsumerState<RefundSimulationCard> createState() =>
      _RefundSimulationCardState();
}

class _RefundSimulationCardState extends ConsumerState<RefundSimulationCard> {
  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  final _controller = TextEditingController();
  Timer? _debounce;
  int? _incomeInCents;
  bool _isUpdatingText = false;
  bool _hasSeededFromProvider = false;

  @override
  void didUpdateWidget(covariant RefundSimulationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.summary.fiscalYear != widget.summary.fiscalYear) {
      _debounce?.cancel();
      _isUpdatingText = true;
      _controller.value = TextEditingValue.empty;
      _isUpdatingText = false;
      _incomeInCents = null;
      _hasSeededFromProvider = false;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // --- currency helpers ---

  /// Formats centavos as "1.234,56" (no symbol — the prefix is in the field).
  String _formatCentsForField(int cents) {
    final value = cents / 100;
    final f = NumberFormat('#,##0.00', 'pt_BR');
    return f.format(value);
  }

  /// Parses a user-typed string into centavos.
  int? _parseToCents(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  // --- input handling ---

  void _onIncomeChanged(String raw) {
    _hasSeededFromProvider = true;
    final cents = _parseToCents(raw);
    _applyFormattedText(cents);

    final targetYear = widget.summary.fiscalYear;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      await _persistAndRecalculate(targetYear, cents);
    });
  }

  void _applyFormattedText(int? cents) {
    _isUpdatingText = true;
    if (cents == null || cents == 0) {
      _controller.value = TextEditingValue.empty;
      _isUpdatingText = false;
      setState(() => _incomeInCents = null);
      return;
    }
    final formatted = _formatCentsForField(cents);
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    _isUpdatingText = false;
    setState(() => _incomeInCents = cents);
  }

  Future<void> _persistAndRecalculate(int fiscalYear, int? cents) async {
    if (!mounted) return;
    await ref.read(grossIncomeUpdaterProvider(fiscalYear)).update(cents);
  }

  // --- simulation ---

  int _effectiveTotalDeductibleInCents(int incomeInCents) {
    final pgbl = widget.summary.categories
        .where((c) => c.category == DeductionCategory.previdenciaPrivada)
        .firstOrNull;
    if (pgbl == null) return widget.summary.totalDeductibleInCents;

    final config =
        FiscalYearTaxConfig.resolve(widget.summary.fiscalYear).config;
    final livePgblCap =
        (incomeInCents * config.pgblMaxRatePercent / 100).round();
    final livePgblDeductible = pgbl.totalInCents.clamp(0, livePgblCap);

    return widget.summary.totalDeductibleInCents -
        pgbl.deductibleInCents +
        livePgblDeductible;
  }

  RefundSimulation? _simulate() {
    final income = _incomeInCents;
    if (income == null || income == 0) return null;
    return ref
        .read(refundSimulationServiceProvider)
        .simulate(
          grossIncomeInCents: income,
          totalDeductibleInCents: _effectiveTotalDeductibleInCents(income),
          fiscalYear: widget.summary.fiscalYear,
        );
  }

  // --- build ---

  @override
  Widget build(BuildContext context) {
    // Load saved income once per fiscal year.
    ref
        .watch(grossAnnualIncomeProvider(widget.summary.fiscalYear))
        .whenData((value) {
          if (!_hasSeededFromProvider && !_isUpdatingText) {
            _hasSeededFromProvider = true;
            if (value != null && value > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted &&
                    !_isUpdatingText &&
                    _incomeInCents == null &&
                    _controller.text.isEmpty) {
                  _applyFormattedText(value);
                }
              });
            }
          }
        });

    final theme = Theme.of(context);
    final simulation = _simulate();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            const SizedBox(height: AppSpacing.md),
            _buildIncomeField(theme),
            if (simulation != null) ...[
              if (simulation.isFallbackTaxTable ||
                  simulation.isProvisionalTaxTable) ...[
                const SizedBox(height: AppSpacing.md),
                _buildTaxTableNotice(theme, simulation),
              ],
              const SizedBox(height: AppSpacing.md),
              _buildRecommendationBanner(theme, simulation),
              const SizedBox(height: AppSpacing.md),
              _buildComparisonRow(theme, simulation),
              const SizedBox(height: AppSpacing.sm),
              _buildBreakdown(theme, simulation),
            ] else if (_incomeInCents == null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Informe sua renda bruta anual para comparar '
                'Modelo Completo e Desconto Simplificado',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        Icon(
          Icons.calculate_outlined,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Simulador Completo vs. Simplificado',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomeField(ThemeData theme) {
    return TextFormField(
      controller: _controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
      ],
      decoration: InputDecoration(
        labelText: 'Renda bruta anual',
        prefixText: r'R$ ',
        border: const OutlineInputBorder(),
        prefixStyle: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      onChanged: (value) {
        if (!_isUpdatingText) _onIncomeChanged(value);
      },
    );
  }

  Widget _buildTaxTableNotice(ThemeData theme, RefundSimulation sim) {
    final String message;
    if (sim.isFallbackTaxTable) {
      final qualifier = sim.isProvisionalTaxTable ? ' provisórios' : '';
      message =
          'Tabela de IRPF de ${sim.requestedFiscalYear} ainda não disponível. '
          'Simulação estimada com parâmetros$qualifier de '
          '${sim.effectiveFiscalYear}.';
    } else {
      message =
          'Tabela de IRPF de ${sim.effectiveFiscalYear} utiliza parâmetros '
          'provisórios até a publicação oficial da Receita Federal.';
    }

    return Container(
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
            size: 18,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationBanner(ThemeData theme, RefundSimulation sim) {
    final Color background;
    final Color foreground;
    final IconData icon;
    final String title;
    final String subtitle;

    switch (sim.recommendedRegime) {
      case TaxRegime.complete:
        background = theme.colorScheme.primaryContainer;
        foreground = theme.colorScheme.onPrimaryContainer;
        icon = Icons.check_circle_outline;
        title = 'Modelo Completo recomendado';
        subtitle =
            'Economia de ${_currency.format(sim.savingsDeltaInCents / 100)} '
            'a mais que o Simplificado';
      case TaxRegime.simplified:
        background = theme.colorScheme.tertiaryContainer;
        foreground = theme.colorScheme.onTertiaryContainer;
        icon = Icons.auto_awesome_outlined;
        title = 'Desconto Simplificado recomendado';
        subtitle =
            'Economia de ${_currency.format(sim.savingsDeltaInCents / 100)} '
            'a mais que o Completo';
      case TaxRegime.tie:
        background = theme.colorScheme.surfaceContainerHighest;
        foreground = theme.colorScheme.onSurfaceVariant;
        icon = Icons.balance_outlined;
        title = 'Mesmo resultado nos dois modelos';
        subtitle =
            'O imposto estimado é igual no Modelo Completo e no Simplificado';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(ThemeData theme, RefundSimulation sim) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _RegimeComparisonTile(
              title: 'Modelo Completo',
              isRecommended: sim.recommendedRegime == TaxRegime.complete,
              deductionLabel: 'Deduções',
              deductionValue: _currency.format(
                sim.totalDeductibleInCents / 100,
              ),
              taxValue: _currency.format(sim.taxWithDeductionsInCents / 100),
              savingsValue: _currency.format(sim.estimatedRefundInCents / 100),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _RegimeComparisonTile(
              title: 'Desconto Simplificado',
              isRecommended: sim.recommendedRegime == TaxRegime.simplified,
              deductionLabel: 'Desconto',
              deductionValue: _currency.format(
                sim.simplifiedDiscountInCents / 100,
              ),
              taxValue: _currency.format(sim.simplifiedTaxInCents / 100),
              savingsValue: _currency.format(
                sim.simplifiedEstimatedRefundInCents / 100,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdown(ThemeData theme, RefundSimulation sim) {
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        title: Text(
          'Ver detalhes',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        children: [
          _DetailRow(
            label: 'IR sem deduções',
            value: _currency.format(sim.taxWithoutDeductionsInCents / 100),
          ),
          const Divider(height: AppSpacing.md),
          _DetailRow(
            label: 'Base de cálculo (Completo)',
            value: _currency.format(sim.taxableBaseInCents / 100),
          ),
          _DetailRow(
            label: 'Alíquota efetiva (Completo)',
            value: '${sim.effectiveRatePercent.toStringAsFixed(2)}%',
          ),
          const Divider(height: AppSpacing.md),
          _DetailRow(
            label: 'Teto do desconto simplificado',
            value: _currency.format(sim.simplifiedDiscountCapInCents / 100),
          ),
          _DetailRow(
            label: 'Base de cálculo (Simplificado)',
            value: _currency.format(sim.simplifiedTaxableBaseInCents / 100),
          ),
          _DetailRow(
            label: 'Alíquota efetiva (Simplificado)',
            value:
                '${sim.simplifiedEffectiveRatePercent.toStringAsFixed(2)}%',
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _RegimeComparisonTile extends StatelessWidget {
  const _RegimeComparisonTile({
    required this.title,
    required this.isRecommended,
    required this.deductionLabel,
    required this.deductionValue,
    required this.taxValue,
    required this.savingsValue,
  });

  final String title;
  final bool isRecommended;
  final String deductionLabel;
  final String deductionValue;
  final String taxValue;
  final String savingsValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = isRecommended
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: isRecommended
            ? theme.colorScheme.primary.withAlpha(15)
            : theme.colorScheme.surfaceContainerLowest,
        border: Border.all(
          color: borderColor,
          width: isRecommended ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isRecommended) ...[
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Melhor',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _TileMetric(label: deductionLabel, value: deductionValue),
          const SizedBox(height: AppSpacing.xs),
          _TileMetric(label: 'IR estimado', value: taxValue),
          const SizedBox(height: AppSpacing.xs),
          _TileMetric(
            label: 'Economia',
            value: savingsValue,
            highlight: isRecommended,
          ),
        ],
      ),
    );
  }
}

class _TileMetric extends StatelessWidget {
  const _TileMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: highlight ? theme.colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
