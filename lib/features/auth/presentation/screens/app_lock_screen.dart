import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:flutter/material.dart';

/// Full-viewport lock and app-switcher privacy screen shown by `AppLockGate`.
///
/// When [isLocked] is `false` (app-switcher privacy shield only), renders the
/// opaque DeduzAí branding without interactive authentication controls.
/// When [isLocked] is `true`, surfaces retry (`"Desbloquear"`), Portuguese
/// lockout feedback, and recovery (`"Continuar sem bloqueio"`) when OS device
/// security is no longer configured.
class AppLockScreen extends StatelessWidget {
  const AppLockScreen({
    required this.isLocked,
    required this.isAuthenticating,
    required this.onUnlockPressed,
    required this.onRecoverPressed,
    this.authError,
    super.key,
  });

  final bool isLocked;
  final bool isAuthenticating;
  final AppLockError? authError;
  final VoidCallback onUnlockPressed;
  final VoidCallback onRecoverPressed;

  String _statusMessage() => switch (authError) {
    null => 'Autentique-se para acessar seus gastos e comprovantes.',
    AppLockError.cancelled =>
      'Autenticação cancelada. Toque em Desbloquear para tentar novamente.',
    AppLockError.lockedOut =>
      'Muitas tentativas sem sucesso. Aguarde alguns instantes ou use a '
          'senha do dispositivo.',
    AppLockError.permanentlyLockedOut =>
      'Biometria bloqueada após várias tentativas. Use a senha do '
          'dispositivo para desbloquear.',
    AppLockError.noDeviceSecurity =>
      'Nenhuma biometria ou senha está configurada neste dispositivo. '
          'Você pode continuar sem o bloqueio do aplicativo.',
    AppLockError.unknown =>
      'Não foi possível concluir a autenticação. Tente novamente.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isError = authError != null && authError != AppLockError.cancelled;

    return Material(
      key: Key(isLocked ? 'app_lock_screen' : 'app_privacy_overlay'),
      color: colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 36,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'DeduzAí',
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    isLocked ? 'Aplicativo bloqueado' : 'Dados protegidos',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (isLocked) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _statusMessage(),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isError
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (authError == AppLockError.noDeviceSecurity)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: isAuthenticating ? null : onRecoverPressed,
                          icon: const Icon(Icons.lock_open_outlined),
                          label: const Text('Continuar sem bloqueio'),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: isAuthenticating ? null : onUnlockPressed,
                          icon: isAuthenticating
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colorScheme.onPrimary,
                                  ),
                                )
                              : const Icon(Icons.fingerprint),
                          label: const Text('Desbloquear'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
