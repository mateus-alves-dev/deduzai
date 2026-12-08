import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/diagnostics/diagnostic_log_service.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/delete_cloud_account_flow.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/export_controller.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/backup/presentation/providers/backup_providers.dart';
import 'package:deduzai/features/growth/presentation/providers/growth_providers.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/settings/domain/local_data_erasure_service.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frequencyAsync = ref.watch(reminderFrequencyProvider);
    final timeOfDayAsync = ref.watch(reminderTimeOfDayProvider);
    final themeModeAsync = ref.watch(themeModeProvider);
    final lockState = ref.watch(appLockControllerProvider);
    final linkStateAsync = shouldWatchAccountantLinkState(context)
        ? ref.watch(accountantLinkStateProvider)
        : const AsyncData(AccountantLinkInfo());

    final frequency = frequencyAsync.value ?? ReminderFrequency.monthly;
    final timeOfDay = timeOfDayAsync.value ?? ReminderTimeOfDay.morning;
    final currentThemeMode = themeModeAsync.value ?? ThemeMode.system;
    final linkState = switch (linkStateAsync) {
      AsyncData(:final value) => value,
      _ => const AccountantLinkInfo(),
    };
    final hasCloudLink =
        linkState.isLinked ||
        linkState.isAuthExpired ||
        linkState.clientUid != null;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const DeduzaiAppBar(title: 'Configurações'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const _SectionHeader('Contador'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(
                linkState.isAuthExpired
                    ? Icons.warning_amber_rounded
                    : Icons.manage_accounts_outlined,
                color: linkState.isAuthExpired ? colorScheme.error : null,
              ),
              title: const Text('Meu Contador'),
              subtitle: Text(
                _accountantSubtitle(linkState),
                style: linkState.isAuthExpired
                    ? TextStyle(color: colorScheme.error)
                    : null,
              ),
              trailing: const Icon(Icons.chevron_right),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              onTap: () => context.push('/settings/accountant'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Notificações'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Lembretes',
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Frequency label
                  Text(
                    'Frequência',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  // Frequency segmented button
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ReminderFrequency>(
                      segments: ReminderFrequency.values
                          .map(
                            (f) => ButtonSegment(
                              value: f,
                              label: Text(f.label),
                            ),
                          )
                          .toList(),
                      selected: {frequency},
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        textStyle: WidgetStateProperty.all(
                          AppTextStyles.labelMedium,
                        ),
                      ),
                      onSelectionChanged: (selected) async {
                        final newFrequency = selected.first;
                        final dao = ref.read(appSettingsDaoProvider);
                        await dao.setValue(
                          AppSettingsKeys.reminderFrequency,
                          newFrequency.name,
                        );
                        await ref
                            .read(notificationSchedulerProvider)
                            .scheduleAll();
                        ref.invalidate(reminderFrequencyProvider);
                      },
                    ),
                  ),

                  // Debug: test notification (dev only)
                  if (kDebugMode) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.bug_report, size: 18),
                        label: const Text('Testar notificação (10s)'),
                        onPressed: () async {
                          final service = ref.read(notificationServiceProvider);
                          final hasPermission = await service.checkPermission();
                          if (!hasPermission) {
                            final granted = await service.requestPermission();
                            if (!granted && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Permissão de notificação negada.',
                                  ),
                                ),
                              );
                              return;
                            }
                          }
                          await service.scheduleMonthlyReminder(
                            DateTime.now().add(const Duration(seconds: 10)),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Notificação agendada para 10 segundos!',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],

                  // Time of day (hidden when disabled)
                  if (frequency != ReminderFrequency.none) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Horário',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ReminderTimeOfDay>(
                        segments: ReminderTimeOfDay.values
                            .map(
                              (t) => ButtonSegment(
                                value: t,
                                label: Text(t.label),
                              ),
                            )
                            .toList(),
                        selected: {timeOfDay},
                        showSelectedIcon: false,
                        style: ButtonStyle(
                          textStyle: WidgetStateProperty.all(
                            AppTextStyles.labelMedium,
                          ),
                        ),
                        onSelectionChanged: (selected) async {
                          final newTime = selected.first;
                          final dao = ref.read(appSettingsDaoProvider);
                          await dao.setValue(
                            AppSettingsKeys.reminderTimeOfDay,
                            newTime.name,
                          );
                          await ref
                              .read(notificationSchedulerProvider)
                              .scheduleAll();
                          ref.invalidate(reminderTimeOfDayProvider);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Aparência'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Tema',
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Sistema'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Claro'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Escuro'),
                        ),
                      ],
                      selected: {currentThemeMode},
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        textStyle: WidgetStateProperty.all(
                          AppTextStyles.labelMedium,
                        ),
                      ),
                      onSelectionChanged: (selected) async {
                        final newMode = selected.first;
                        final dao = ref.read(appSettingsDaoProvider);
                        final value = switch (newMode) {
                          ThemeMode.light => 'light',
                          ThemeMode.dark => 'dark',
                          _ => 'system',
                        };
                        await dao.setValue(
                          AppSettingsKeys.themeMode,
                          value,
                        );
                        ref.invalidate(themeModeProvider);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Segurança'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.lock_outline),
                  title: const Text('Bloqueio do aplicativo'),
                  subtitle: const Text(
                    'Usar biometria ou senha do dispositivo',
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  value: lockState.enabled,
                  onChanged: (value) async {
                    final controller = ref.read(
                      appLockControllerProvider.notifier,
                    );
                    if (value) {
                      final result = await controller.enableLock();
                      if (result == BiometricAuthResult.notAvailable &&
                          context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Configure biometria ou senha nas configurações '
                              'do dispositivo para ativar o bloqueio.',
                            ),
                          ),
                        );
                      }
                    } else {
                      await controller.disableLock();
                    }
                  },
                ),
                if (lockState.enabled) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tempo para bloquear',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<BiometricGracePeriod>(
                            segments: BiometricGracePeriod.values
                                .map(
                                  (period) => ButtonSegment(
                                    value: period,
                                    label: Text(period.label),
                                  ),
                                )
                                .toList(),
                            selected: {lockState.gracePeriod},
                            showSelectedIcon: false,
                            style: ButtonStyle(
                              textStyle: WidgetStateProperty.all(
                                AppTextStyles.labelMedium,
                              ),
                            ),
                            onSelectionChanged: (selected) async {
                              await ref
                                  .read(appLockControllerProvider.notifier)
                                  .setGracePeriod(selected.first);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Automação'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.repeat),
              title: const Text('Recorrências'),
              subtitle: const Text('Gerencie gastos que se repetem'),
              trailing: const Icon(Icons.chevron_right),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              onTap: () => context.push('/recurring'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Dados'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Backup e restauração'),
                  subtitle: const Text(
                    'Exporte ou restaure seus dados localmente',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  onTap: () => context.push('/settings/backup'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.archive_outlined),
                  title: const Text('Comprovantes arquivados'),
                  subtitle: const Text('Comprovantes de gastos excluídos'),
                  trailing: const Icon(Icons.chevron_right),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  onTap: () => context.push('/receipts/archived'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    'Apagar todos os dados',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  subtitle: const Text(
                    'Remove permanentemente despesas, comprovantes e ajustes',
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  onTap: () => _confirmAndEraseAllData(
                    context,
                    ref,
                    linkState: linkState,
                  ),
                ),
                if (hasCloudLink) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.cloud_off_outlined,
                      color: colorScheme.error,
                    ),
                    title: Text(
                      'Excluir conta na nuvem',
                      style: TextStyle(color: colorScheme.error),
                    ),
                    subtitle: const Text(
                      'Revoga o acesso do contador e apaga os dados na nuvem',
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colorScheme.error,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    onTap: () => _deleteCloudAccount(context, ref),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Compartilhar'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Builder(
              builder: (tileContext) => ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Indicar o DeduzAí'),
                subtitle: const Text(
                  'Convide amigos e familiares para organizar o IR',
                ),
                trailing: const Icon(Icons.chevron_right),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                onTap: () => _shareAppInvite(tileContext, ref),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Suporte'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Reportar problema'),
              subtitle: const Text(
                'Compartilhe um diagnóstico técnico sem dados pessoais',
              ),
              trailing: const Icon(Icons.chevron_right),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              onTap: () => _showReportProblemDialog(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionHeader('Legal'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Política de Privacidade'),
                  trailing: const Icon(Icons.chevron_right),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  onTap: () => context.push('/settings/privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Termos de Uso'),
                  trailing: const Icon(Icons.chevron_right),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  onTap: () => context.push('/settings/terms'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _AppInfoFooter(),
        ],
      ),
    );
  }

  Future<void> _shareAppInvite(
    BuildContext tileContext,
    WidgetRef ref,
  ) async {
    final messenger = ScaffoldMessenger.of(tileContext);
    final shareOrigin = exportShareOrigin(tileContext);
    try {
      await ref
          .read(growthShareControllerProvider.notifier)
          .shareInvite(shareOrigin: shareOrigin);
    } on Object {
      if (!tileContext.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível abrir o compartilhamento. Tente novamente.',
          ),
        ),
      );
    }
  }

  String _accountantSubtitle(AccountantLinkInfo linkState) {
    if (linkState.isAuthExpired) {
      return 'Sessão expirada — toque para reconectar';
    }
    if (linkState.isLinked) {
      final name = linkState.accountantName?.trim();
      final crc = linkState.accountantCrc?.trim();
      final formattedCrc = (crc == null || crc.isEmpty)
          ? null
          : (crc.toUpperCase().startsWith('CRC') ? crc : 'CRC $crc');
      if (name != null && name.isNotEmpty && formattedCrc != null) {
        return '$name • $formattedCrc';
      }
      if (name != null && name.isNotEmpty) {
        return name;
      }
      if (formattedCrc != null) {
        return formattedCrc;
      }
      return 'Sincronização ativa';
    }
    return 'Sincronize com seu contador usando código de convite';
  }

  Future<void> _deleteCloudAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final outcome = await showDeleteCloudAccountFlow(
      context,
      ref,
      showSuccessSnackBar: false,
    );
    if (!context.mounted) return;
    if (outcome == DeleteCloudAccountOutcome.deletedCloudAndLocal) {
      final messenger = ScaffoldMessenger.of(context);
      context.go('/onboarding');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Conta na nuvem e dados locais apagados definitivamente.',
          ),
        ),
      );
    } else if (outcome == DeleteCloudAccountOutcome.deletedCloudKeptLocal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Conta na nuvem excluída. Seus dados locais foram mantidos.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmAndEraseAllData(
    BuildContext context,
    WidgetRef ref, {
    required AccountantLinkInfo linkState,
  }) async {
    final colorScheme = Theme.of(context).colorScheme;
    final destructiveStyle = FilledButton.styleFrom(
      backgroundColor: colorScheme.error,
      foregroundColor: colorScheme.onError,
    );
    final hasCloudLink =
        linkState.isLinked ||
        linkState.isAuthExpired ||
        linkState.clientUid != null;

    if (hasCloudLink) {
      await _confirmAndEraseLinkedData(
        context,
        ref,
        linkState: linkState,
        destructiveStyle: destructiveStyle,
      );
      return;
    }

    final step1Confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apagar todos os dados?'),
        content: const Text(
          'Esta ação excluirá permanentemente todas as despesas, '
          'comprovantes (imagens e PDFs), dependentes, recorrências, '
          'filtros salvos e preferências deste dispositivo.\n\n'
          'Recomendamos criar um backup local em Configurações > Dados > '
          'Backup e restauração antes de continuar.',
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
    );

    if (step1Confirmed != true || !context.mounted) return;

    final step2Confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar exclusão permanente'),
        content: const Text(
          'Tem certeza? Esta ação não pode ser desfeita e todos os '
          'registros locais serão apagados definitivamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: destructiveStyle,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Apagar tudo permanentemente'),
          ),
        ],
      ),
    );

    if (step2Confirmed != true || !context.mounted) return;

    await _executeLocalErasureAndNavigate(context, ref);
  }

  Future<void> _confirmAndEraseLinkedData(
    BuildContext context,
    WidgetRef ref, {
    required AccountantLinkInfo linkState,
    required ButtonStyle destructiveStyle,
  }) async {
    final accountantName = linkState.accountantName?.trim();
    final linkedPrefix = accountantName != null && accountantName.isNotEmpty
        ? 'Este dispositivo está conectado ao contador $accountantName.'
        : 'Este dispositivo possui uma conta na nuvem vinculada.';

    final choice = await showDialog<_LinkedErasureChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apagar todos os dados?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$linkedPrefix\n\n'
                'Escolha se deseja excluir também sua conta e todos os '
                'registros na nuvem ou apenas desconectar e apagar os dados '
                'salvos neste aparelho.',
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                style: destructiveStyle,
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(_LinkedErasureChoice.cloudAndLocal),
                child: const Text('Apagar conta na nuvem e dados locais'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => Navigator.of(
                  dialogContext,
                ).pop(_LinkedErasureChoice.localOnly),
                child: const Text('Desconectar e apagar só este dispositivo'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(_LinkedErasureChoice.cancel),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (choice == null ||
        choice == _LinkedErasureChoice.cancel ||
        !context.mounted) {
      return;
    }

    if (choice == _LinkedErasureChoice.cloudAndLocal) {
      final outcome = await showDeleteCloudAccountFlow(
        context,
        ref,
        allowKeepLocalChoice: false,
        showSuccessSnackBar: false,
      );
      if (!context.mounted) return;
      if (outcome == DeleteCloudAccountOutcome.deletedCloudAndLocal) {
        final messenger = ScaffoldMessenger.of(context);
        context.go('/onboarding');
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Conta na nuvem e dados locais apagados definitivamente.',
            ),
          ),
        );
      }
      return;
    }

    final step2Confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar exclusão permanente'),
        content: const Text(
          'Tem certeza? Esta ação desconectará este aparelho da conta na '
          'nuvem e apagará definitivamente todos os dados locais. Os dados '
          'já sincronizados permanecem na nuvem.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: destructiveStyle,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Apagar tudo permanentemente'),
          ),
        ],
      ),
    );

    if (step2Confirmed != true || !context.mounted) return;

    final reviewSyncService = ref.read(expenseReviewSyncServiceProvider);
    final linkService = ref.read(accountantLinkServiceProvider);
    final authService = ref.read(accountantAuthServiceProvider);
    try {
      await reviewSyncService.stopAndClearOnUnlink();
    } on Object {
      // Best-effort review listener cleanup before erasing local tables.
    }
    try {
      await linkService.unlinkAccountant();
    } on Object {
      // Fallback if server unlink cannot complete (e.g. offline or expired).
    }
    try {
      await authService.signOut();
    } on Object {
      // Best-effort credential sign-out.
    }

    if (!context.mounted) return;
    await _executeLocalErasureAndNavigate(context, ref);
  }

  Future<void> _executeLocalErasureAndNavigate(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      await ref.read(localDataErasureServiceProvider).eraseAllData();
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível apagar os dados. Tente novamente.',
            ),
          ),
        );
      }
      return;
    }

    ref.read(appLockControllerProvider.notifier).reset();
    ref
      ..invalidate(onboardingControllerProvider)
      ..invalidate(themeModeProvider)
      ..invalidate(reminderFrequencyProvider)
      ..invalidate(reminderTimeOfDayProvider)
      ..invalidate(monthlyReminderEnabledProvider)
      ..invalidate(notificationBannerShouldShowProvider)
      ..invalidate(lastBackupAtProvider);

    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    context.go('/onboarding');
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Todos os dados locais foram apagados.'),
      ),
    );
  }

  Future<void> _showReportProblemDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final shouldShare = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reportar problema'),
        content: const Text(
          'Precisa de ajuda? Entre em contato pelo e-mail '
          '${AppLegalConfig.supportEmail} ou envie um relatório técnico.\n\n'
          'Nenhum dado pessoal ou fiscal (como CPF, CNPJ, valores ou '
          'comprovantes) é incluído — apenas a versão do aplicativo, '
          'sistema operacional e registros técnicos anonimizados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Compartilhar diagnóstico'),
          ),
        ],
      ),
    );

    if (shouldShare != true || !context.mounted) return;

    try {
      final file = await ref
          .read(diagnosticLogServiceProvider)
          .writeReportFile();
      await ref.read(diagnosticFileSharerProvider)(
        filePath: file.path,
        subject: 'Diagnóstico DeduzAí',
      );
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível gerar o relatório de diagnóstico.',
            ),
          ),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        bottom: AppSpacing.xs,
      ),
      child: Text(
        title,
        style: AppTextStyles.labelMedium.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _AppInfoFooter extends ConsumerWidget {
  const _AppInfoFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionAsync = ref.watch(appVersionProvider);
    final version = versionAsync.value;

    return Column(
      children: [
        Text(
          'DeduzAí',
          style: AppTextStyles.labelMedium.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        if (version != null) ...[
          const SizedBox(height: 2),
          Text(
            'Versão $version',
            style: AppTextStyles.labelMedium.copyWith(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          '© 2026 DeduzAí',
          style: AppTextStyles.labelMedium.copyWith(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ],
    );
  }
}

enum _LinkedErasureChoice { cloudAndLocal, localOnly, cancel }
