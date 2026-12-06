import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/features/annual_summary/domain/refund_simulation_service.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/export_controller.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/domain/share_card_data_builder.dart';
import 'package:deduzai/features/growth/presentation/providers/growth_providers.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_card_canvas.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet with live preview, format selector, privacy opt-in toggle,
/// and share trigger for the user's IR summary card.
class ShareSummaryCardSheet extends ConsumerStatefulWidget {
  const ShareSummaryCardSheet({
    required this.fiscalYear,
    super.key,
  });

  final int fiscalYear;

  static Future<void> show(
    BuildContext context, {
    required int fiscalYear,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ShareSummaryCardSheet(fiscalYear: fiscalYear),
  );

  @override
  ConsumerState<ShareSummaryCardSheet> createState() =>
      _ShareSummaryCardSheetState();
}

class _ShareSummaryCardSheetState extends ConsumerState<ShareSummaryCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  ShareCardFormat _format = ShareCardFormat.square;
  bool _showEstimatedSavings = false;

  RefundSimulation? _computeSimulation(
    AnnualSummary summary,
    int? grossIncomeInCents,
  ) {
    if (grossIncomeInCents == null || grossIncomeInCents <= 0) {
      return null;
    }
    final effectiveDeductible =
        ShareCardDataBuilder.effectiveTotalDeductibleInCents(
          summary,
          grossIncomeInCents,
        );
    return ref
        .read(refundSimulationServiceProvider)
        .simulate(
          grossIncomeInCents: grossIncomeInCents,
          totalDeductibleInCents: effectiveDeductible,
          fiscalYear: widget.fiscalYear,
        );
  }

  ShareCardData _buildCardData(
    AnnualSummary summary,
    TaxReadinessReport readiness,
    int? grossIncomeInCents,
  ) {
    final simulation = _computeSimulation(summary, grossIncomeInCents);
    final baseData = ref
        .read(shareCardDataBuilderProvider)
        .build(
          summary: summary,
          readiness: readiness,
          simulation: simulation,
          format: _format,
        );
    return baseData.copyWith(
      showEstimatedSavings:
          _showEstimatedSavings && baseData.canShowEstimatedSavings,
    );
  }

  Future<void> _share(
    BuildContext buttonContext,
    ShareCardData cardData,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final shareOrigin = exportShareOrigin(buttonContext);
    try {
      await ref
          .read(growthShareControllerProvider.notifier)
          .shareCard(
            boundaryKey: _cardKey,
            data: cardData,
            shareOrigin: shareOrigin,
          );
    } on Object {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível compartilhar o cartão. Tente novamente.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summaryAsync = ref.watch(annualSummaryProvider(widget.fiscalYear));
    final readinessAsync = ref.watch(
      taxReadinessAuditProvider(widget.fiscalYear),
    );
    final grossIncome = ref
        .watch(grossAnnualIncomeProvider(widget.fiscalYear))
        .value;
    final isSharing = ref.watch(growthShareControllerProvider);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: switch ((summaryAsync, readinessAsync)) {
          (AsyncData(:final value), AsyncData(value: final readiness)) =>
            _buildContent(
              context,
              theme,
              _buildCardData(value, readiness, grossIncome),
              isSharing: isSharing,
            ),
          (AsyncError(), _) || (_, AsyncError()) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: Text(
                'Não foi possível preparar o cartão de compartilhamento.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          _ => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ThemeData theme,
    ShareCardData cardData, {
    required bool isSharing,
  }) {
    final canOptIn = cardData.canShowEstimatedSavings;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Compartilhar resumo do IR',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Seus dados pessoais, CPF, CNPJ e valores exatos ficam protegidos.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FittedBox(
                child: RepaintBoundary(
                  key: _cardKey,
                  child: ShareCardCanvas(data: cardData),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<ShareCardFormat>(
          segments: ShareCardFormat.values
              .map(
                (format) => ButtonSegment(
                  value: format,
                  label: Text(format.label),
                ),
              )
              .toList(),
          selected: {_format},
          showSelectedIcon: false,
          onSelectionChanged: isSharing
              ? null
              : (selected) => setState(() => _format = selected.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mostrar economia estimada'),
          subtitle: Text(
            canOptIn
                ? 'Exibe apenas a estimativa de economia no IR com aviso legal'
                : 'Informe sua renda anual na simulação de restituição para '
                      'habilitar',
          ),
          value: cardData.isShowingEstimatedSavings,
          onChanged: canOptIn && !isSharing
              ? (value) => setState(() => _showEstimatedSavings = value)
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        Builder(
          builder: (buttonContext) => FilledButton.icon(
            onPressed: isSharing
                ? null
                : () => _share(buttonContext, cardData),
            icon: isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.share_outlined),
            label: Text(
              isSharing ? 'Gerando cartão...' : 'Compartilhar cartão',
            ),
          ),
        ),
      ],
    );
  }
}
