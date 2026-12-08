import 'dart:async';

import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/accountant_sign_in_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/invite_qr_scanner_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/lgpd_consent_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the invite-code / QR accountant linking modal sheet.
///
/// Returns `true` when linking completes, or `false` if cancelled.
Future<bool> showAccountantLinkFlowSheet(
  BuildContext context, {
  bool isSwitching = false,
}) async {
  final linked = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => AccountantLinkFlowSheet(
      isSwitching: isSwitching,
    ),
  );
  return linked ?? false;
}

/// Multi-step modal sheet handling invite-code/QR lookup, accountant
/// confirmation, on-demand authentication, LGPD consent, and link activation.
class AccountantLinkFlowSheet extends ConsumerStatefulWidget {
  const AccountantLinkFlowSheet({
    this.isSwitching = false,
    super.key,
  });

  final bool isSwitching;

  @override
  ConsumerState<AccountantLinkFlowSheet> createState() =>
      _AccountantLinkFlowSheetState();
}

class _AccountantLinkFlowSheetState
    extends ConsumerState<AccountantLinkFlowSheet> {
  final _codeController = TextEditingController();

  bool _isBusy = false;
  String? _errorMessage;
  ValidatedAccountantResult? _validatedAccountant;
  String? _validatedCode;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _scanQrCode() async {
    if (_isBusy) return;
    final scannedCode = await showInviteQrScannerSheet(context);
    if (!mounted || scannedCode == null) return;
    _codeController.text = scannedCode;
    await _verifyCode();
  }

  Future<void> _verifyCode() async {
    if (_isBusy) return;
    final normalized = AccountantLinkService.normalizeInviteCode(
      _codeController.text,
    );

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(accountantLinkServiceProvider)
          .validateInviteCode(normalized);
      if (!mounted) return;
      setState(() {
        _validatedAccountant = result;
        _validatedCode = normalized;
        _errorMessage = null;
      });
    } on AccountantLinkException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.userMessage);
      }
    } on AccountantSyncException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.userMessage);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Não foi possível verificar o código. Tente novamente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _continueAfterConfirmation() async {
    final validated = _validatedAccountant;
    final code = _validatedCode;
    if (validated == null || code == null || _isBusy) return;

    final authService = ref.read(accountantAuthServiceProvider);
    if (!authService.isSignedIn) {
      final signedIn = await showAccountantSignInSheet(context);
      if (!mounted || !signedIn) {
        return;
      }
    }

    if (!mounted) return;
    final consented = await showLgpdConsentSheet(
      context,
      accountantName: validated.displayName,
      accountantCrc: validated.crc,
    );
    if (!mounted || !consented) {
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(accountantLinkServiceProvider)
          .linkAccountant(inviteCode: code);
      unawaited(ref.read(outboxSyncEngineProvider).flush());
      unawaited(ref.read(expenseReviewSyncServiceProvider).startListening());
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AccountantLinkException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.userMessage);
      }
    } on AccountantSyncException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.userMessage);
      }
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Não foi possível ativar o vínculo com o contador. '
              'Tente novamente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final validated = _validatedAccountant;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: validated == null
              ? _buildCodeEntryStep(context, colorScheme, tokens)
              : _buildConfirmationStep(
                  context,
                  colorScheme,
                  tokens,
                  validated,
                ),
        ),
      ),
    );
  }

  Widget _buildCodeEntryStep(
    BuildContext context,
    ColorScheme colorScheme,
    DeduzaiThemeExtension tokens,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isSwitching ? 'Trocar de contador' : 'Vincular contador',
          style: AppTextStyles.titleLarge.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.isSwitching
              ? 'Digite o código do novo contador ou escaneie o QR code. '
                    'Suas despesas e comprovantes locais serão preservados.'
              : 'Digite o código de convite ou escaneie o QR code fornecido '
                    'pelo seu contador.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _codeController,
          enabled: !_isBusy,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          onChanged: (_) {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
          onSubmitted: (_) => _verifyCode(),
          decoration: InputDecoration(
            labelText: 'Código de convite',
            hintText: 'Ex.: DEDUZ-SILVA',
            prefixIcon: const Icon(Icons.confirmation_number_outlined),
            suffixIcon: IconButton(
              tooltip: 'Escanear QR code',
              onPressed: _isBusy ? null : _scanQrCode,
              icon: const Icon(Icons.qr_code_scanner),
            ),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _InlineErrorBanner(message: _errorMessage!, tokens: tokens),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _isBusy ? null : _verifyCode,
          child: _isBusy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Verificar código'),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }

  Widget _buildConfirmationStep(
    BuildContext context,
    ColorScheme colorScheme,
    DeduzaiThemeExtension tokens,
    ValidatedAccountantResult validated,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isSwitching
              ? 'Confirmar troca para este contador'
              : 'Confirmar vínculo',
          style: AppTextStyles.titleLarge.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.isSwitching
              ? 'Ao confirmar, o contador anterior perde acesso à nuvem '
                    'imediatamente e seus registros locais continuam intactos.'
              : 'Confira os dados do contador antes de entrar e aceitar o '
                    'consentimento LGPD.',
          style: AppTextStyles.bodyMedium.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.ledgerBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_outlined,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      validated.displayName,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'CRC: ${validated.crc}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_validatedCode != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Código: $_validatedCode',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _InlineErrorBanner(message: _errorMessage!, tokens: tokens),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _isBusy ? null : _continueAfterConfirmation,
          child: _isBusy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Continuar'),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: _isBusy
              ? null
              : () => setState(() {
                  _validatedAccountant = null;
                  _validatedCode = null;
                  _errorMessage = null;
                }),
          child: const Text('Alterar código'),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.tokens,
  });

  final String message;
  final DeduzaiThemeExtension tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.badgeErrorBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tokens.badgeErrorFg.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: tokens.badgeErrorFg,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: tokens.badgeErrorFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
