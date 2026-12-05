import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class BackupRestoreScreen extends ConsumerWidget {
  const BackupRestoreScreen({super.key});

  static final DateFormat _dateTimeFormat = DateFormat("dd/MM/yyyy 'às' HH:mm");

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastBackupAsync = ref.watch(lastBackupAtProvider);
    final operationState = ref.watch(backupControllerProvider);
    final isBusy = operationState.isBusy;
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !isBusy,
      child: Stack(
        children: [
          Scaffold(
            appBar: const DeduzaiAppBar(title: 'Backup e restauração'),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _LastBackupStatusCard(
                  lastBackupAsync: lastBackupAsync,
                  dateTimeFormat: _dateTimeFormat,
                ),
                const SizedBox(height: AppSpacing.sm),
                _RetentionCard(colorScheme: colorScheme),
                const SizedBox(height: AppSpacing.sm),
                const _UnencryptedBackupNoticeCard(),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _handleCreateBackup(context, ref),
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('Criar backup'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _handleRestoreBackup(context, ref),
                    icon: const Icon(Icons.restore),
                    label: const Text('Restaurar backup'),
                  ),
                ),
              ],
            ),
          ),
          if (isBusy) _NonDismissibleProgressOverlay(state: operationState),
        ],
      ),
    );
  }

  Future<void> _handleCreateBackup(BuildContext context, WidgetRef ref) async {
    try {
      final result = await ref
          .read(backupControllerProvider.notifier)
          .createAndShareBackup();
      if (!context.mounted) return;

      final missing = result.missingReceiptsCount;
      final missingNoun = missing == 1
          ? 'comprovante não foi encontrado'
          : 'comprovantes não foram encontrados';
      final message = missing > 0
          ? 'Backup criado com aviso: $missing $missingNoun no dispositivo.'
          : 'Backup criado com sucesso.';
      _showSnackBar(context, message);
    } on BackupException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.userMessage, isError: true);
    } on Object {
      if (!context.mounted) return;
      _showSnackBar(
        context,
        'Não foi possível criar o backup.',
        isError: true,
      );
    }
  }

  Future<void> _handleRestoreBackup(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(backupControllerProvider.notifier);

    final StagedBackup? staged;
    try {
      staged = await controller.pickAndInspectBackup();
    } on BackupException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.userMessage, isError: true);
      return;
    } on Object {
      if (!context.mounted) return;
      _showSnackBar(
        context,
        'Arquivo de backup inválido ou corrompido.',
        isError: true,
      );
      return;
    }

    if (staged == null || !context.mounted) return;

    final confirmed = await _showRestoreConfirmationDialog(
      context,
      staged.preview,
    );
    if (confirmed != true) {
      await controller.cancelStagedRestore(staged);
      return;
    }

    try {
      await controller.confirmAndRestore(staged);
      if (!context.mounted) return;
      _showSnackBar(context, 'Backup restaurado com sucesso.');
    } on BackupException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.userMessage, isError: true);
    } on Object {
      if (!context.mounted) return;
      _showSnackBar(
        context,
        'Não foi possível restaurar o backup.',
        isError: true,
      );
    }
  }

  Future<bool?> _showRestoreConfirmationDialog(
    BuildContext context,
    RestorePreview preview,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final formattedDate = _dateTimeFormat.format(preview.createdAt.toLocal());

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurar backup?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PreviewRow(label: 'Data do backup', value: formattedDate),
            const SizedBox(height: AppSpacing.xs),
            _PreviewRow(
              label: 'Despesas',
              value: '${preview.expenseCount}',
            ),
            if (preview.archivedExpenseCount > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              _PreviewRow(
                label: 'Despesas arquivadas',
                value: '${preview.archivedExpenseCount}',
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            _PreviewRow(
              label: 'Comprovantes',
              value: '${preview.receiptCount}',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: colorScheme.error,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Os dados atuais deste dispositivo serão substituídos '
                      'pelos dados do backup.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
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
}

class _LastBackupStatusCard extends StatelessWidget {
  const _LastBackupStatusCard({
    required this.lastBackupAsync,
    required this.dateTimeFormat,
  });

  final AsyncValue<DateTime?> lastBackupAsync;
  final DateFormat dateTimeFormat;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final lastBackup = lastBackupAsync.value;
    final statusText = lastBackup == null
        ? 'Nenhum backup realizado'
        : 'Último backup em ${dateTimeFormat.format(lastBackup.toLocal())}';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(
              lastBackup == null
                  ? Icons.cloud_off_outlined
                  : Icons.verified_outlined,
              size: 28,
              color: lastBackup == null
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Status do backup', style: AppTextStyles.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    statusText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RetentionCard extends StatelessWidget {
  const _RetentionCard({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Guarde seus comprovantes por 5 anos',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'A Receita Federal exige a guarda dos comprovantes fiscais '
              'por pelo menos 5 anos. O backup do DeduzAí é gerado '
              'inteiramente offline no seu dispositivo, sem envio para '
              'servidores externos.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnencryptedBackupNoticeCard extends StatelessWidget {
  const _UnencryptedBackupNoticeCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final warningColor = isDark ? AppColors.warningDark : AppColors.warning;
    final warningBg =
        isDark ? AppColors.warningBgDark : AppColors.warningBgLight;

    return Card(
      margin: EdgeInsets.zero,
      color: warningBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: warningColor.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lock_open_outlined,
                  size: 20,
                  color: warningColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Aviso de privacidade do backup',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: warningColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'O arquivo .zip exportado não é criptografado nem protegido '
              'por senha e contém dados fiscais e comprovantes sensíveis. '
              'Guarde-o apenas em um local privado e confiável (como iCloud '
              'Drive, Google Drive pessoal ou armazenamento seguro) e evite '
              'enviá-lo por canais públicos ou compartilhados.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _NonDismissibleProgressOverlay extends StatelessWidget {
  const _NonDismissibleProgressOverlay({required this.state});

  final BackupOperationState state;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      BackupOperationState.creatingBackup => 'Criando backup...',
      BackupOperationState.inspectingBackup => 'Verificando backup...',
      BackupOperationState.restoringBackup => 'Restaurando backup...',
      BackupOperationState.idle => '',
    };

    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: Card(
            margin: const EdgeInsets.all(AppSpacing.lg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: AppSpacing.md),
                  Text(label, style: AppTextStyles.titleMedium),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
