import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/domain/outbox_sync_engine.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/accountant_link_flow_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/accountant_sign_in_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/delete_cloud_account_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Settings screen for managing optional cloud sync with an accountant.
class MyAccountantScreen extends ConsumerStatefulWidget {
  const MyAccountantScreen({super.key});

  @override
  ConsumerState<MyAccountantScreen> createState() => _MyAccountantScreenState();
}

class _MyAccountantScreenState extends ConsumerState<MyAccountantScreen> {
  static final DateFormat _dateTimeFormat = DateFormat("dd/MM/yyyy 'às' HH:mm");

  bool _isActionRunning = false;

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : null,
        ),
      );
  }

  Future<void> _openLinkFlow({bool isSwitching = false}) async {
    final linked = await showAccountantLinkFlowSheet(
      context,
      isSwitching: isSwitching,
    );
    if (linked && mounted) {
      _showSnackBar(
        isSwitching
            ? 'Contador atualizado com sucesso.'
            : 'Contador conectado com sucesso.',
      );
    }
  }

  Future<void> _reauthenticate() async {
    final authenticated = await showAccountantSignInSheet(
      context,
      isReauth: true,
    );
    if (!authenticated || !mounted) return;

    setState(() => _isActionRunning = true);
    try {
      await ref.read(accountantLinkServiceProvider).markAuthRestored();
      unawaited(ref.read(outboxSyncEngineProvider).flush());
      unawaited(ref.read(expenseReviewSyncServiceProvider).startListening());
      _showSnackBar('Sessão confirmada. Sincronização retomada.');
    } on Object {
      _showSnackBar(
        'Não foi possível retomar a sincronização agora.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isActionRunning = false);
      }
    }
  }

  Future<void> _syncNow() async {
    if (_isActionRunning) return;
    setState(() => _isActionRunning = true);
    try {
      final result = await ref.read(outboxSyncEngineProvider).flush();
      await ref.read(expenseReviewSyncServiceProvider).refreshOnce();
      if (!mounted) return;

      if (result.authExpired) {
        _showSnackBar(
          'Sua sessão expirou. Entre novamente para sincronizar.',
          isError: true,
        );
      } else if (result.failedCount > 0) {
        _showSnackBar(
          'Sincronização concluída com ${result.failedCount} item(ns) '
          'pendente(s) de ajuste.',
        );
      } else {
        _showSnackBar('Sincronização concluída.');
      }
    } on Object {
      _showSnackBar(
        'Não foi possível sincronizar agora. Tente novamente.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isActionRunning = false);
      }
    }
  }

  Future<void> _disconnectAccountant() async {
    if (_isActionRunning) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Desconectar contador?'),
        content: const Text(
          'A sincronização em nuvem será interrompida e o acesso do contador '
          'aos seus documentos será revogado imediatamente.\n\n'
          '100% das suas despesas, comprovantes e dependentes permanecerão '
          'salvos offline neste dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Desconectar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isActionRunning = true);
    try {
      await ref.read(expenseReviewSyncServiceProvider).stopAndClearOnUnlink();
      await ref.read(accountantLinkServiceProvider).unlinkAccountant();
      _showSnackBar(
        'Contador desconectado. Seus dados locais foram mantidos offline.',
      );
    } on AccountantLinkException catch (error) {
      unawaited(ref.read(expenseReviewSyncServiceProvider).startListening());
      _showSnackBar(error.userMessage, isError: true);
    } on Object {
      unawaited(ref.read(expenseReviewSyncServiceProvider).startListening());
      _showSnackBar(
        'Não foi possível desconectar o contador. Tente novamente.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isActionRunning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final linkAsync = ref.watch(accountantLinkStateProvider);
    final pendingCountAsync = ref.watch(pendingOutboxCountProvider);
    final failedItemsAsync = ref.watch(failedPermanentOutboxProvider);
    final progressListenable = ref
        .watch(outboxSyncEngineProvider)
        .progressListenable;

    return Scaffold(
      appBar: const DeduzaiAppBar(title: 'Meu Contador'),
      body: linkAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _ErrorStateView(
          onRetry: () => ref.invalidate(accountantLinkStateProvider),
        ),
        data: (link) {
          final showLinkedView =
              link.activeAccountantId != null &&
              (link.isLinked || link.isAuthExpired);

          if (!showLinkedView) {
            return _UnlinkedView(
              isBusy: _isActionRunning,
              onLinkTap: _openLinkFlow,
            );
          }

          final pendingCount = pendingCountAsync.value ?? 0;
          final failedItems =
              failedItemsAsync.value ?? const <SyncOutboxRow>[];

          return ValueListenableBuilder<OutboxSyncProgress>(
            valueListenable: progressListenable,
            builder: (context, progress, _) => _LinkedView(
              link: link,
              pendingCount: pendingCount,
              failedItems: failedItems,
              progress: progress,
              isBusy: _isActionRunning,
              dateTimeFormat: _dateTimeFormat,
              onReauthenticate: _reauthenticate,
              onSyncNow: _syncNow,
              onSwitchAccountant: () => _openLinkFlow(isSwitching: true),
              onDisconnect: _disconnectAccountant,
              onDeleteCloudAccount: () =>
                  showDeleteCloudAccountFlow(context, ref),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: colorScheme.error),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Não foi possível carregar o status do contador.',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnlinkedView extends StatelessWidget {
  const _UnlinkedView({
    required this.isBusy,
    required this.onLinkTap,
  });

  final bool isBusy;
  final VoidCallback onLinkTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.cloud_off_outlined,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modo offline ativo',
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Sincronização em nuvem 100% opcional',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Seus lançamentos, comprovantes e dependentes funcionam '
                  'normalmente offline no dispositivo. Caso tenha um código '
                  'de convite ou QR code de um contador parceiro, você pode '
                  'vincular sua área de trabalho quando desejar.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const _BenefitRow(
                  icon: Icons.verified_user_outlined,
                  text:
                      'Nenhum dado sai do aparelho sem sua conta e '
                      'consentimento LGPD explícito.',
                ),
                const SizedBox(height: AppSpacing.sm),
                const _BenefitRow(
                  icon: Icons.fact_check_outlined,
                  text:
                      'Receba status de revisão e sugestões do seu contador '
                      'diretamente nos gastos.',
                ),
                const SizedBox(height: AppSpacing.sm),
                const _BenefitRow(
                  icon: Icons.link_off_outlined,
                  text:
                      'Desconecte a qualquer momento mantendo todos os seus '
                      'registros salvos offline.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.ledgerSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.ledgerBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 20,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Quando ativada, a sincronização utiliza servidores no '
                  'Brasil (São Paulo — southamerica-east1).',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: isBusy ? null : onLinkTap,
          icon: const Icon(Icons.qr_code_2_outlined),
          label: const Text('Vincular contador'),
        ),
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkedView extends StatelessWidget {
  const _LinkedView({
    required this.link,
    required this.pendingCount,
    required this.failedItems,
    required this.progress,
    required this.isBusy,
    required this.dateTimeFormat,
    required this.onReauthenticate,
    required this.onSyncNow,
    required this.onSwitchAccountant,
    required this.onDisconnect,
    required this.onDeleteCloudAccount,
  });

  final AccountantLinkInfo link;
  final int pendingCount;
  final List<SyncOutboxRow> failedItems;
  final OutboxSyncProgress progress;
  final bool isBusy;
  final DateFormat dateTimeFormat;
  final VoidCallback onReauthenticate;
  final VoidCallback onSyncNow;
  final VoidCallback onSwitchAccountant;
  final VoidCallback onDisconnect;
  final VoidCallback onDeleteCloudAccount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;
    final accountantName =
        link.accountantName != null && link.accountantName!.trim().isNotEmpty
        ? link.accountantName!
        : 'Contador conectado';
    final crc = link.accountantCrc;
    final linkedAt = link.linkedAt;
    final lastSyncedAt = link.lastSyncedAt;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (link.isAuthExpired) ...[
          _AuthExpiredBanner(
            tokens: tokens,
            isBusy: isBusy,
            onReauthenticate: onReauthenticate,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (progress.isSyncing) ...[
          _SyncProgressBanner(progress: progress, tokens: tokens),
          const SizedBox(height: AppSpacing.md),
        ],
        if (failedItems.isNotEmpty) ...[
          _PermanentFailuresCard(
            failedItems: failedItems,
            tokens: tokens,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: link.isAuthExpired
                            ? tokens.badgeWarningBg
                            : tokens.badgeSuccessBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        link.isAuthExpired
                            ? Icons.warning_amber_rounded
                            : Icons.verified_outlined,
                        color: link.isAuthExpired
                            ? tokens.badgeWarningFg
                            : tokens.badgeSuccessFg,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountantName,
                            style: AppTextStyles.titleMedium,
                          ),
                          if (crc != null && crc.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              crc,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                if (linkedAt != null) ...[
                  _InfoRow(
                    label: 'Conectado em',
                    value: dateTimeFormat.format(linkedAt.toLocal()),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                _InfoRow(
                  label: 'Sincronização',
                  value: lastSyncedAt != null
                      ? 'Última em ${dateTimeFormat.format(
                          lastSyncedAt.toLocal(),
                        )}'
                      : 'Aguardando primeira sincronização',
                ),
                const SizedBox(height: AppSpacing.xs),
                _InfoRow(
                  label: 'Fila de envio',
                  value: pendingCount > 0
                      ? 'Pendente de envio: $pendingCount'
                      : 'Tudo sincronizado',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: (isBusy || link.isAuthExpired || progress.isSyncing)
              ? null
              : onSyncNow,
          icon: const Icon(Icons.sync),
          label: const Text('Sincronizar agora'),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: isBusy ? null : onSwitchAccountant,
          icon: const Icon(Icons.swap_horiz),
          label: const Text('Trocar de contador'),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: isBusy ? null : onDisconnect,
          icon: Icon(Icons.link_off, color: tokens.badgeWarningFg),
          label: Text(
            'Desconectar contador',
            style: TextStyle(color: tokens.badgeWarningFg),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: isBusy ? null : onDeleteCloudAccount,
          icon: Icon(Icons.delete_forever_outlined, color: colorScheme.error),
          label: Text(
            'Excluir conta na nuvem',
            style: TextStyle(color: colorScheme.error),
          ),
        ),
      ],
    );
  }
}

class _AuthExpiredBanner extends StatelessWidget {
  const _AuthExpiredBanner({
    required this.tokens,
    required this.isBusy,
    required this.onReauthenticate,
  });

  final DeduzaiThemeExtension tokens;
  final bool isBusy;
  final VoidCallback onReauthenticate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.badgeWarningBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: tokens.badgeWarningFg.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.lock_clock_outlined, color: tokens.badgeWarningFg),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Sessão expirada',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: tokens.badgeWarningFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Entre novamente para retomar a sincronização com seu contador. '
            'Seus registros locais continuam seguros.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: isBusy ? null : onReauthenticate,
            child: const Text('Entrar novamente'),
          ),
        ],
      ),
    );
  }
}

class _SyncProgressBanner extends StatelessWidget {
  const _SyncProgressBanner({
    required this.progress,
    required this.tokens,
  });

  final OutboxSyncProgress progress;
  final DeduzaiThemeExtension tokens;

  @override
  Widget build(BuildContext context) {
    final ratio = progress.totalCount > 0
        ? (progress.processedCount / progress.totalCount).clamp(0.0, 1.0)
        : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.ledgerSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.ledgerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enviando dados... '
            '${progress.processedCount}/${progress.totalCount}',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(value: ratio),
        ],
      ),
    );
  }
}

class _PermanentFailuresCard extends StatelessWidget {
  const _PermanentFailuresCard({
    required this.failedItems,
    required this.tokens,
  });

  final List<SyncOutboxRow> failedItems;
  final DeduzaiThemeExtension tokens;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.badgeErrorBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: tokens.badgeErrorFg.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: tokens.badgeErrorFg),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Alguns itens não puderam ser enviados',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: tokens.badgeErrorFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final item in failedItems) ...[
            Text(
              '• ${item.lastError ??
                  'Erro ao sincronizar ${item.entityType}.'}',
              style: AppTextStyles.bodyMedium.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
