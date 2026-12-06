import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Branded, theme-independent visual card rendered to PNG for sharing.
class ShareCardCanvas extends StatelessWidget {
  const ShareCardCanvas({
    required this.data,
    super.key,
  });

  final ShareCardData data;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  @override
  Widget build(BuildContext context) {
    final isStories = data.format == ShareCardFormat.stories;
    final horizontalPad = isStories ? 26.0 : 20.0;
    final verticalPad = isStories ? 34.0 : 16.0;

    return SizedBox(
      width: data.format.logicalWidth,
      height: data.format.logicalHeight,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.secondary,
              AppColors.secondaryLight,
              AppColors.primaryDark,
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: verticalPad,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _HeaderBar(fiscalYear: data.fiscalYear, isStories: isStories),
              if (isStories) ...[
                _StoriesIntroBanner(isReady: data.readinessScore == 100),
              ],
              _ReadinessHeroPanel(
                score: data.readinessScore,
                isStories: isStories,
                compact: !isStories && data.isShowingEstimatedSavings,
              ),
              if (data.isShowingEstimatedSavings)
                _EstimatedSavingsPanel(
                  formattedAmount: _currency.format(
                    data.estimatedSavingsInCents! / 100,
                  ),
                  isStories: isStories,
                ),
              _MilestonesRow(
                organizedReceiptsCount: data.organizedReceiptsCount,
                activeCategoriesCount: data.activeCategoriesCount,
                isStories: isStories,
                compact: !isStories && data.isShowingEstimatedSavings,
              ),
              _FooterBar(isStories: isStories),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.fiscalYear,
    required this.isStories,
  });

  final int fiscalYear;
  final bool isStories;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: isStories ? 34 : 28,
          height: isStories ? 34 : 28,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: 0.4),
            ),
          ),
          child: Icon(
            Icons.receipt_long_rounded,
            size: isStories ? 19 : 16,
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'DeduzAí',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: isStories ? 20 : 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        const Spacer(),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isStories ? 12 : 10,
            vertical: isStories ? 6 : 4,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            'IR $fiscalYear',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 13 : 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryLight,
              fontFeatures: AppTextStyles.tabularFeatures,
            ),
          ),
        ),
      ],
    );
  }
}

class _StoriesIntroBanner extends StatelessWidget {
  const _StoriesIntroBanner({required this.isReady});

  final bool isReady;

  @override
  Widget build(BuildContext context) {
    return Text(
      isReady
          ? 'Meu Imposto de Renda está 100% organizado.'
          : 'Meus gastos dedutíveis organizados o ano todo.',
      style: const TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.25,
        color: Colors.white,
      ),
    );
  }
}

class _ReadinessHeroPanel extends StatelessWidget {
  const _ReadinessHeroPanel({
    required this.score,
    required this.isStories,
    required this.compact,
  });

  final int score;
  final bool isStories;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isReady = score == 100;
    final statusLabel = isReady ? 'Tudo pronto para o IR' : 'Pronto para o IR';

    return Container(
      padding: EdgeInsets.all(isStories ? 20 : (compact ? 12 : 16)),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: isStories ? 14 : 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    SizedBox(height: compact ? 2 : 4),
                    Text(
                      'Índice de prontidão fiscal',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: isStories ? 13 : 11,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$score%',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: isStories ? 38 : (compact ? 26 : 32),
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  height: 1.05,
                  color: Colors.white,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: isStories ? 10 : (compact ? 6 : 8),
              color: AppColors.primaryLight,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimatedSavingsPanel extends StatelessWidget {
  const _EstimatedSavingsPanel({
    required this.formattedAmount,
    required this.isStories,
  });

  final String formattedAmount;
  final bool isStories;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isStories ? 18 : 14,
        vertical: isStories ? 16 : 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Economia estimada no IR',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 13 : 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryLight,
            ),
          ),
          SizedBox(height: isStories ? 4 : 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formattedAmount,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: isStories ? 24 : 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                height: 1.15,
                color: Colors.white,
                fontFeatures: AppTextStyles.tabularFeatures,
              ),
            ),
          ),
          SizedBox(height: isStories ? 6 : 3),
          Text(
            AppGrowthConfig.estimateDisclaimer,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 11 : 9.5,
              height: 1.25,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestonesRow extends StatelessWidget {
  const _MilestonesRow({
    required this.organizedReceiptsCount,
    required this.activeCategoriesCount,
    required this.isStories,
    required this.compact,
  });

  final int organizedReceiptsCount;
  final int activeCategoriesCount;
  final bool isStories;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final receiptsLabel = organizedReceiptsCount == 1
        ? 'Comprovante guardado'
        : 'Comprovantes guardados';
    final categoriesLabel = activeCategoriesCount == 1
        ? 'Categoria dedutível'
        : 'Categorias dedutíveis';

    return Row(
      children: [
        Expanded(
          child: _MilestoneTile(
            value: '$organizedReceiptsCount',
            label: receiptsLabel,
            isStories: isStories,
            compact: compact,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MilestoneTile(
            value: '$activeCategoriesCount',
            label: categoriesLabel,
            isStories: isStories,
            compact: compact,
          ),
        ),
      ],
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({
    required this.value,
    required this.label,
    required this.isStories,
    required this.compact,
  });

  final String value;
  final String label;
  final bool isStories;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isStories ? 16 : 12,
        vertical: isStories ? 16 : (compact ? 8 : 12),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 28 : (compact ? 20 : 24),
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1.1,
              color: Colors.white,
              fontFeatures: AppTextStyles.tabularFeatures,
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 12 : 10.5,
              fontWeight: FontWeight.w500,
              height: 1.2,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterBar extends StatelessWidget {
  const _FooterBar({required this.isStories});

  final bool isStories;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Gastos dedutíveis organizados sem estresse',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: isStories ? 12 : 10.5,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'deduzai.app',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: isStories ? 13 : 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryLight,
          ),
        ),
      ],
    );
  }
}
