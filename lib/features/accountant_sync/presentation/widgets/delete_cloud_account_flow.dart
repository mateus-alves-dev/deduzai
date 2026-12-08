import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/accountant_sign_in_sheet.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/settings/domain/local_data_erasure_service.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Outcome returned by [showDeleteCloudAccountFlow].
enum DeleteCloudAccountOutcome {
  cancelled,
  deletedCloudKeptLocal,
  deletedCloudAndLocal,
}

/// Opens the two-step cloud account deletion confirmation flow.
Future<DeleteCloudAccountOutcome?> showDeleteCloudAccountFlow(
  BuildContext context,
  WidgetRef ref, {
  bool allowKeepLocalChoice = true,
  bool showSuccessSnackBar = true,
}) async {
  final colorScheme = Theme.of(context).colorScheme;
  final destructiveStyle = FilledButton.styleFrom(
    backgroundColor: colorScheme.error,
    foregroundColor: colorScheme.onError,
  );
  var eraseLocalToo = !allowKeepLocalChoice;

  final step1Confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Excluir conta na nuvem?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                allowKeepLocalChoice
                    ? 'Esta ação revogará permanentemente o acesso do seu '
                          'contador, apagará todos os registros e comprovantes '
                          'sincronizados na nuvem (região southamerica-east1) '
                          'e excluirá sua conta de autenticação na nuvem.'
                    : 'Esta ação revogará permanentemente o acesso do seu '
                          'contador, apagará todos os registros e comprovantes '
                          'sincronizados na nuvem (região southamerica-east1), '
                          'excluirá sua conta de autenticação e removerá '
                          'todos os dados locais deste dispositivo.',
              ),
              if (allowKeepLocalChoice) ...[
                const SizedBox(height: AppSpacing.md),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: eraseLocalToo,
                  onChanged: (value) => setDialogState(
                    () => eraseLocalToo = value ?? false,
                  ),
                  title: const Text(
                    'Também apagar despesas e comprovantes deste dispositivo',
                  ),
                  subtitle: const Text(
                    'Se desmarcado, todo o seu histórico local permanece salvo '
                    'offline neste aparelho.',
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: destructiveStyle,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    ),
  );

  if (step1Confirmed != true || !context.mounted) {
    return DeleteCloudAccountOutcome.cancelled;
  }

  final step2Confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Confirmar exclusão permanente da conta'),
      content: Text(
        eraseLocalToo
            ? 'Tem certeza? Esta ação não pode ser desfeita. Sua conta na '
                  'nuvem, os dados sincronizados e todos os dados locais deste '
                  'dispositivo serão apagados definitivamente.'
            : 'Tem certeza? Esta ação não pode ser desfeita. Sua conta na '
                  'nuvem e os dados sincronizados serão apagados '
                  'definitivamente. Seus dados locais permanecerão salvos '
                  'neste dispositivo.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destructiveStyle,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Excluir conta na nuvem'),
        ),
      ],
    ),
  );

  if (step2Confirmed != true || !context.mounted) {
    return DeleteCloudAccountOutcome.cancelled;
  }

  final linkService = ref.read(accountantLinkServiceProvider);
  final reviewSyncService = ref.read(expenseReviewSyncServiceProvider);

  final deleted = await _executeCloudDeleteWithReauth(
    context,
    linkService: linkService,
  );
  if (!deleted) {
    return DeleteCloudAccountOutcome.cancelled;
  }

  try {
    await reviewSyncService.stopAndClearOnUnlink();
  } on Object {
    // Best-effort review listener cleanup after cloud deletion succeeds.
  }

  if (eraseLocalToo) {
    if (!context.mounted) {
      return DeleteCloudAccountOutcome.deletedCloudKeptLocal;
    }
    try {
      await ref.read(localDataErasureServiceProvider).eraseAllData();
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Conta na nuvem excluída, mas não foi possível apagar os dados '
              'locais. Tente novamente.',
            ),
          ),
        );
      }
      return DeleteCloudAccountOutcome.deletedCloudKeptLocal;
    }

    if (context.mounted) {
      _resetLocalProvidersAfterErasure(ref);
      if (showSuccessSnackBar) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Conta na nuvem e dados locais apagados definitivamente.',
            ),
          ),
        );
      }
    }
    return DeleteCloudAccountOutcome.deletedCloudAndLocal;
  }

  if (showSuccessSnackBar && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Conta na nuvem excluída. Seus dados locais foram mantidos.',
        ),
      ),
    );
  }
  return DeleteCloudAccountOutcome.deletedCloudKeptLocal;
}

Future<bool> _executeCloudDeleteWithReauth(
  BuildContext context, {
  required AccountantLinkService linkService,
}) async {
  try {
    await linkService.deleteCloudAccount();
    return true;
  } on RequiresRecentLoginException {
    if (!context.mounted) return false;
    final reauthenticated = await showAccountantSignInSheet(
      context,
      isReauth: true,
    );
    if (!reauthenticated) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Confirmação de identidade cancelada. Sua conta na nuvem não '
              'foi excluída.',
            ),
          ),
        );
      }
      return false;
    }
    if (!context.mounted) return false;
    try {
      await linkService.deleteCloudAccount();
      return true;
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_cloudDeleteErrorMessage(error))),
        );
      }
      return false;
    }
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_cloudDeleteErrorMessage(error))),
      );
    }
    return false;
  }
}

void _resetLocalProvidersAfterErasure(WidgetRef ref) {
  ref.read(appLockControllerProvider.notifier).reset();
  ref
    ..invalidate(onboardingControllerProvider)
    ..invalidate(themeModeProvider)
    ..invalidate(reminderFrequencyProvider)
    ..invalidate(reminderTimeOfDayProvider)
    ..invalidate(monthlyReminderEnabledProvider)
    ..invalidate(notificationBannerShouldShowProvider)
    ..invalidate(lastBackupAtProvider);
}

String _cloudDeleteErrorMessage(Object error) =>
    error is AccountantSyncException
    ? error.userMessage
    : 'Não foi possível excluir sua conta na nuvem. Tente novamente.';
