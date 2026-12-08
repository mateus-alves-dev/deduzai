import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';

/// Opens the Brazilian Portuguese LGPD consent summary modal sheet before
/// activating cloud synchronization with the selected accountant.
///
/// Returns `true` when the taxpayer taps `"Concordar e conectar"`, or `false`
/// when declined or dismissed.
Future<bool> showLgpdConsentSheet(
  BuildContext context, {
  required String accountantName,
  required String accountantCrc,
}) async {
  final accepted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => LgpdConsentSheet(
      accountantName: accountantName,
      accountantCrc: accountantCrc,
    ),
  );
  return accepted ?? false;
}

/// Explicit LGPD consent sheet disclosing sensitive health receipt sharing,
/// São Paulo (`southamerica-east1`) storage, LGPD roles, and revocation rights.
class LgpdConsentSheet extends StatelessWidget {
  const LgpdConsentSheet({
    required this.accountantName,
    required this.accountantCrc,
    super.key,
  });

  final String accountantName;
  final String accountantCrc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.deduzaiColors;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.privacy_tip_outlined,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Consentimento LGPD',
                    style: AppTextStyles.titleLarge.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.ledgerBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contador selecionado',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    accountantName,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (accountantCrc.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'CRC: $accountantCrc',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ConsentPoint(
              icon: Icons.medical_information_outlined,
              title: 'Dados compartilhados e saúde (LGPD)',
              body:
                  'Suas despesas dedutíveis, dependentes, check-ins mensais, '
                  'perfil tributário e comprovantes fiscais — incluindo '
                  'comprovantes médicos e hospitalares que contêm dados '
                  'pessoais sensíveis de saúde — serão compartilhados com o '
                  'contador escolhido.',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _ConsentPoint(
              icon: Icons.lock_outline,
              title: 'Armazenamento criptografado em São Paulo',
              body:
                  'Os dados sincronizados são armazenados com criptografia no '
                  'Firebase em São Paulo (southamerica-east1), com acesso '
                  'restrito a você e ao contador ativo.',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _ConsentPoint(
              icon: Icons.badge_outlined,
              title: 'Papéis LGPD (Controlador e Operador)',
              body:
                  'O Contador atua como Controlador do dossiê fiscal '
                  'compartilhado e das revisões; o DeduzAí atua como Operador '
                  'técnico da infraestrutura.',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _ConsentPoint(
              icon: Icons.link_off_outlined,
              title: 'Revogação a qualquer momento',
              body:
                  'Você pode revogar este consentimento tocando em '
                  '"Desconectar contador". O acesso do contador na nuvem é '
                  'interrompido imediatamente e todos os seus dados locais '
                  'permanecem salvos offline no dispositivo.',
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Concordar e conectar'),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsentPoint extends StatelessWidget {
  const _ConsentPoint({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.ledgerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: AppSpacing.sm),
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
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
