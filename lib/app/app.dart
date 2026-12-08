import 'dart:async';

import 'package:deduzai/app/router.dart';
import 'package:deduzai/app/widgets/share_intake_coordinator.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/auth/presentation/widgets/app_lock_gate.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeduzAiApp extends ConsumerWidget {
  const DeduzAiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'DeduzAí',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) => AppLockGate(
        child: _AccountantSyncLifecycleCoordinator(
          child: ShareIntakeCoordinator(router: router, child: child!),
        ),
      ),
    );
  }
}

class _AccountantSyncLifecycleCoordinator extends ConsumerStatefulWidget {
  const _AccountantSyncLifecycleCoordinator({required this.child});

  final Widget child;

  @override
  ConsumerState<_AccountantSyncLifecycleCoordinator> createState() =>
      _AccountantSyncLifecycleCoordinatorState();
}

class _AccountantSyncLifecycleCoordinatorState
    extends ConsumerState<_AccountantSyncLifecycleCoordinator>
    with WidgetsBindingObserver {
  bool _isLinked = false;
  String? _activeClientUid;
  String? _activeAccountantId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual<AsyncValue<AccountantLinkInfo>>(
      accountantLinkStateProvider,
      (_, next) => _handleLinkState(next),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isLinked) {
      _triggerCloudSync();
    }
  }

  void _handleLinkState(AsyncValue<AccountantLinkInfo> next) {
    if (next is! AsyncData<AccountantLinkInfo>) {
      return;
    }

    final linkInfo = next.value;
    if (!linkInfo.isLinked) {
      _isLinked = false;
      _activeClientUid = null;
      _activeAccountantId = null;
      return;
    }

    final becameLinkedOrSwitched =
        !_isLinked ||
        _activeClientUid != linkInfo.clientUid ||
        _activeAccountantId != linkInfo.activeAccountantId;

    _isLinked = true;
    _activeClientUid = linkInfo.clientUid;
    _activeAccountantId = linkInfo.activeAccountantId;

    if (becameLinkedOrSwitched) {
      _triggerCloudSync();
    }
  }

  void _triggerCloudSync() {
    if (!mounted || !_isLinked) return;
    final reviewService = ref.read(expenseReviewSyncServiceProvider);
    final outboxEngine = ref.read(outboxSyncEngineProvider);
    final fiscalConfigService = ref.read(
      cloudFiscalYearConfigServiceProvider,
    );

    unawaited(_runSafely(reviewService.startListening));
    unawaited(_runSafely(outboxEngine.flush));
    unawaited(
      _runSafely(
        () => fiscalConfigService.refreshIfLinked(DateTime.now().year),
      ),
    );
  }

  Future<void> _runSafely(Future<Object?> Function() action) async {
    try {
      await action();
    } on Object {
      // Recoverable sync errors are handled inside each sync service.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
