import 'dart:async';
import 'dart:collection';

import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:deduzai/features/expense_entry/data/share_intake_service.dart';
import 'package:deduzai/features/expense_entry/presentation/widgets/receipt_timeout_dialog.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ShareIntakeCoordinator extends ConsumerStatefulWidget {
  const ShareIntakeCoordinator({
    required this.router,
    required this.child,
    super.key,
  });

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<ShareIntakeCoordinator> createState() =>
      _ShareIntakeCoordinatorState();
}

class _ShareIntakeCoordinatorState extends ConsumerState<ShareIntakeCoordinator>
    with WidgetsBindingObserver {
  final _pending = Queue<SharedFilePayload>();
  StreamSubscription<SharedFilePayload>? _subscription;
  Completer<void>? _accessChange;
  bool _handling = false;
  bool _showProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.router.routerDelegate.addListener(_scheduleIntake);
    ref.listenManual(appLockControllerProvider, (_, _) => _scheduleIntake());
    if (!ref.read(initialOnboardingCompletedProvider)) {
      ref.listenManual(
        onboardingControllerProvider,
        (_, _) => _scheduleIntake(),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_listenForShares());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.router.routerDelegate.removeListener(_scheduleIntake);
    unawaited(_subscription?.cancel());
    _accessChange?.complete();
    for (final payload in _pending) {
      unawaited(payload.deleteStagingFile());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _scheduleIntake();

  Future<void> _listenForShares() async {
    final channel = ref.read(shareIntakeChannelProvider);
    try {
      final initial = await channel.getInitialSharedFile();
      if (!mounted) {
        await initial?.deleteStagingFile();
        return;
      }
      if (initial != null) _enqueue(initial);
    } on MissingPluginException {
      return;
    } on PlatformException {
      if (!mounted) return;
      _enqueue(const SharedFilePayload(error: ShareIntakeException.unreadable));
    }
    _subscription = channel.events.listen(
      _enqueue,
      onError: (Object error) {
        if (error is! MissingPluginException && mounted) {
          _enqueue(
            const SharedFilePayload(error: ShareIntakeException.unreadable),
          );
        }
      },
    );
  }

  bool get _canPresent {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return false;
    }
    final lock = ref.read(appLockControllerProvider);
    if (lock.isLocked || lock.isPrivacyOverlayVisible) return false;
    return (ref.read(initialOnboardingCompletedProvider) ||
            (ref.read(onboardingControllerProvider).value ?? false)) &&
        widget.router.routerDelegate.currentConfiguration.uri.path !=
            '/onboarding';
  }

  void _enqueue(SharedFilePayload payload) {
    _pending.addLast(payload);
    _scheduleIntake();
  }

  void _scheduleIntake() {
    scheduleMicrotask(() {
      if (!mounted || !_canPresent) return;
      final access = _accessChange;
      _accessChange = null;
      access?.complete();
      if (!_handling && _pending.isNotEmpty) unawaited(_processNext());
    });
  }

  Future<bool> _waitForAccess() async {
    while (mounted && !_canPresent) {
      await (_accessChange ??= Completer<void>()).future;
    }
    return mounted;
  }

  Future<void> _processNext() async {
    _handling = true;
    setState(() => _showProgress = true);
    final payload = _pending.removeFirst();
    String? unsavedPath;
    try {
      final intake = await ref
          .read(shareIntakeServiceProvider)
          .process(
            payload,
            onTimeout: _askWhetherToWait,
          );
      unsavedPath = intake.receipt.imagePath;
      if (!await _waitForAccess() || !mounted) return;
      setState(() => _showProgress = false);
      if (intake.hadExtraFiles) {
        _showMessage('Apenas o primeiro comprovante foi importado.');
      }
      final form = widget.router.push<void>(
        '/expenses/new',
        extra: intake.receipt,
      );
      unsavedPath = null;
      await form;
    } on PdfImportException catch (error) {
      await _showError(error.message);
    } on ShareIntakeException catch (error) {
      await _showError(error.message);
    } on Exception {
      await _showError(ShareIntakeException.unreadable.message);
    } finally {
      if (unsavedPath != null) {
        await ReceiptStorageHelper.deleteCopy(unsavedPath);
      }
      _handling = false;
      if (mounted) {
        setState(() => _showProgress = false);
        _scheduleIntake();
      }
    }
  }

  Future<bool> _askWhetherToWait() async {
    if (!await _waitForAccess() || !mounted) return false;
    final navigator = widget.router.routerDelegate.navigatorKey.currentState;
    if (navigator == null) return false;
    setState(() => _showProgress = false);
    final wait = await showReceiptTimeoutDialog(navigator.context);
    if (mounted) setState(() => _showProgress = wait);
    return wait;
  }

  Future<void> _showError(String message) async {
    if (await _waitForAccess() && mounted) _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (_showProgress) ...[
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 16),
                  Text(
                    'Lendo comprovante…',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
