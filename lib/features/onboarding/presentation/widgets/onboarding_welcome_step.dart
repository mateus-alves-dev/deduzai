import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';

/// Step 1 of initial onboarding: introduces DeduzAí's tax-deduction value
/// proposition and invites the user to begin setup.
class OnboardingWelcomeStep extends StatelessWidget {
  const OnboardingWelcomeStep({
    required this.onStart,
    this.onHasAccountantCode,
    super.key,
  });

  final VoidCallback onStart;
  final VoidCallback? onHasAccountantCode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.deduzaiColors;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: tokens.heroSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: tokens.heroCardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: tokens.heroCardSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.heroCardBorder),
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            size: 24,
                            color: tokens.heroProgressFill,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Organize suas deduções do Imposto de Renda o ano '
                          'todo',
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: tokens.heroOnSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Com o DeduzAí você registra gastos dedutíveis no '
                          'dia a dia e chega na declaração com tudo pronto.',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: tokens.heroMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _HighlightRow(
                    icon: Icons.category_outlined,
                    title: 'Categorias dedutíveis cobertas',
                    description:
                        'Acompanhe Saúde, Educação, Previdência, Pensão e '
                        'Dependentes em um só lugar.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _HighlightRow(
                    icon: Icons.receipt_long_outlined,
                    title: 'Comprovantes sempre à mão',
                    description:
                        'Fotografe recibos e notas fiscais na hora para não '
                        'perder nenhuma dedução.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _HighlightRow(
                    icon: Icons.calculate_outlined,
                    title: 'Simulação de economia no IR',
                    description:
                        'Acompanhe limites anuais e estime sua economia '
                        'tributária ao longo do ano.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: onStart,
            child: const Text('Começar'),
          ),
          if (onHasAccountantCode != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: onHasAccountantCode,
              child: const Text('Tenho código de contador'),
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: colorScheme.onSecondaryContainer,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.titleMedium.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
