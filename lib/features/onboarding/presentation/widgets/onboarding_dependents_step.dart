import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/deduction_caps.dart';
import 'package:deduzai/core/domain/models/relationship.dart';
import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/dependents/presentation/widgets/dependent_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Step 3 of initial onboarding: explains per-dependent IR deduction benefits
/// and optionally lets the user register initial dependents via the standard
/// [DependentFormSheet].
class OnboardingDependentsStep extends ConsumerWidget {
  const OnboardingDependentsStep({required this.onContinue, super.key});

  final VoidCallback onContinue;

  static final _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  static final _dateFmt = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dependentsAsync = ref.watch(dependentListProvider);
    final perDependent = DeductionCaps.dependentDeductionFor(
      DateTime.now().year,
    );
    final formattedDeduction = _currency.format(perDependent / 100);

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
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.people_outline,
                        size: 36,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Cadastre seus dependentes (opcional)',
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Cada dependente cadastrado aumenta sua dedução anual no '
                    'Imposto de Renda em $formattedDeduction e melhora a '
                    'estimativa da sua restituição.',
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => DependentFormSheet.show(context),
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('Adicionar dependente'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  dependentsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: LinearProgressIndicator(),
                    ),
                    error: (error, _) => Text(
                      'Erro ao carregar dependentes: $error',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                    data: (dependents) => _DependentsList(
                      dependents: dependents,
                      dateFmt: _dateFmt,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: onContinue,
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }
}

class _DependentsList extends StatelessWidget {
  const _DependentsList({required this.dependents, required this.dateFmt});

  final List<Dependent> dependents;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (dependents.isEmpty) {
      return Text(
        'Você também pode adicionar ou editar dependentes depois no Resumo '
        'Anual.',
        style: AppTextStyles.bodyMedium.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < dependents.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              leading: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.categoryDependentes.withAlpha(30),
                child: Text(
                  dependents[i].name.isNotEmpty
                      ? dependents[i].name[0].toUpperCase()
                      : '?',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.categoryDependentes,
                  ),
                ),
              ),
              title: Text(dependents[i].name),
              subtitle: Text(
                '${Relationship.fromValue(dependents[i].relationship).label} · '
                '${dateFmt.format(dependents[i].birthDate)}',
              ),
              trailing: const Icon(Icons.edit_outlined, size: 20),
              onTap: () => DependentFormSheet.show(
                context,
                dependent: dependents[i],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
