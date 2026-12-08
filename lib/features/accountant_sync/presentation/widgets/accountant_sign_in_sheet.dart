import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the on-demand cloud authentication modal sheet.
///
/// Returns `true` when authentication succeeds, or `false` if cancelled.
Future<bool> showAccountantSignInSheet(
  BuildContext context, {
  bool isReauth = false,
  TargetPlatform? platformOverride,
}) async {
  final authenticated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => AccountantSignInSheet(
      isReauth: isReauth,
      platformOverride: platformOverride,
    ),
  );
  return authenticated ?? false;
}

/// On-demand cloud authentication sheet supporting Sign in with Apple (on iOS
/// with equal prominence), Google Sign-In, and Email/Password.
class AccountantSignInSheet extends ConsumerStatefulWidget {
  const AccountantSignInSheet({
    this.isReauth = false,
    this.platformOverride,
    super.key,
  });

  final bool isReauth;
  final TargetPlatform? platformOverride;

  @override
  ConsumerState<AccountantSignInSheet> createState() =>
      _AccountantSignInSheetState();
}

class _AccountantSignInSheetState extends ConsumerState<AccountantSignInSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _showEmailSection = false;
  bool _isCreateAccountMode = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _runAuthAction(Future<void> Function() action) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await action();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AuthCancelledException {
      if (mounted) {
        setState(() => _errorMessage = null);
      }
    } on AuthFailedException catch (error) {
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
              'Não foi possível concluir a autenticação. Tente novamente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signInWithApple() {
    final authService = ref.read(accountantAuthServiceProvider);
    return _runAuthAction(
      widget.isReauth
          ? authService.reauthenticateWithApple
          : authService.signInWithApple,
    );
  }

  Future<void> _signInWithGoogle() {
    final authService = ref.read(accountantAuthServiceProvider);
    return _runAuthAction(
      widget.isReauth
          ? authService.reauthenticateWithGoogle
          : authService.signInWithGoogle,
    );
  }

  Future<void> _submitEmail() {
    final authService = ref.read(accountantAuthServiceProvider);
    final email = _emailController.text;
    final password = _passwordController.text;

    if (widget.isReauth) {
      return _runAuthAction(
        () => authService.reauthenticateWithEmail(
          email: email,
          password: password,
        ),
      );
    }

    if (_isCreateAccountMode) {
      return _runAuthAction(
        () => authService.createAccountWithEmail(
          email: email,
          password: password,
        ),
      );
    }

    return _runAuthAction(
      () => authService.signInWithEmail(
        email: email,
        password: password,
        createIfMissing: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectivePlatform =
        widget.platformOverride ?? Theme.of(context).platform;
    final showApple = effectivePlatform == TargetPlatform.iOS;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final providerButtonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(double.infinity, 48),
      fixedSize: const Size.fromHeight(48),
    );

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.isReauth
                    ? 'Confirmar identidade'
                    : 'Entrar para conectar',
                style: AppTextStyles.titleLarge.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.isReauth
                    ? 'Entre novamente para confirmar sua conta e retomar a '
                          'sincronização em nuvem com segurança.'
                    : 'Use uma conta para ativar o vínculo com seu contador. '
                          'Seus dados locais continuam salvos no dispositivo.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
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
                          _errorMessage!,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: tokens.badgeErrorFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (showApple) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: providerButtonStyle,
                    onPressed: _isLoading ? null : _signInWithApple,
                    icon: const Icon(Icons.apple, size: 22),
                    label: const Text('Continuar com a Apple'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: providerButtonStyle,
                  onPressed: _isLoading ? null : _signInWithGoogle,
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                  label: const Text('Continuar com o Google'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: providerButtonStyle,
                  onPressed: _isLoading
                      ? null
                      : () => setState(
                          () => _showEmailSection = !_showEmailSection,
                        ),
                  icon: Icon(
                    _showEmailSection
                        ? Icons.expand_less
                        : Icons.email_outlined,
                    size: 20,
                  ),
                  label: const Text('Continuar com e-mail'),
                ),
              ),
              if (_showEmailSection) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.ledgerBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!widget.isReauth) ...[
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('Entrar'),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('Criar conta'),
                            ),
                          ],
                          selected: {_isCreateAccountMode},
                          showSelectedIcon: false,
                          onSelectionChanged: _isLoading
                              ? null
                              : (selection) => setState(
                                  () => _isCreateAccountMode = selection.first,
                                ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextField(
                        controller: _emailController,
                        enabled: !_isLoading,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'E-mail',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _passwordController,
                        enabled: !_isLoading,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _submitEmail(),
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Mostrar senha'
                                : 'Ocultar senha',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                        onPressed: _isLoading ? null : _submitEmail,
                        child: Text(
                          widget.isReauth
                              ? 'Confirmar com e-mail'
                              : (_isCreateAccountMode
                                    ? 'Criar conta com e-mail'
                                    : 'Entrar com e-mail'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_isLoading) ...[
                const SizedBox(height: AppSpacing.md),
                const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
