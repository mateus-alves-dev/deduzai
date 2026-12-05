import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Step 4 of initial onboarding: confirms setup completion and offers direct
/// entry into first expense creation (`/expenses/new`) or exploring the app
/// (`/expenses`).
class OnboardingReadyStep extends StatelessWidget {
  const OnboardingReadyStep({
    required this.onRegisterFirstExpense,
    required this.onExploreApp,
    super.key,
  });

  final VoidCallback? onRegisterFirstExpense;
  final VoidCallback? onExploreApp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_outline,
                      size: 48,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Tudo pronto!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Seu DeduzAí está configurado. Comece registrando seu '
                    'primeiro gasto dedutível ou explore o aplicativo.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onRegisterFirstExpense,
            icon: const Icon(Icons.add),
            label: const Text('Registrar primeiro gasto'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: onExploreApp,
            child: const Text('Explorar o app'),
          ),
        ],
      ),
    );
  }
}
