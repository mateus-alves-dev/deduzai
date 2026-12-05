import 'dart:async';

import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/auth/presentation/screens/app_lock_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root wrapper placed inside `MaterialApp.router(builder: ...)` that observes
/// application lifecycle transitions and renders the privacy shield / lock
/// screen above the entire navigation stack without resetting routes or forms.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final initialState = ref.read(appLockControllerProvider);
    if (initialState.isLocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ref.read(appLockControllerProvider.notifier).authenticate());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(
      ref.read(appLockControllerProvider.notifier).handleLifecycleChange(state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(appLockControllerProvider);
    final showOverlay = lockState.isLocked || lockState.isPrivacyOverlayVisible;

    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: showOverlay,
          child: ExcludeFocus(
            excluding: showOverlay,
            child: widget.child,
          ),
        ),
        if (showOverlay)
          Positioned.fill(
            child: AppLockScreen(
              isLocked: lockState.isLocked,
              isAuthenticating: lockState.isAuthenticating,
              authError: lockState.authError,
              onUnlockPressed: () => unawaited(
                ref.read(appLockControllerProvider.notifier).authenticate(),
              ),
              onRecoverPressed: () => unawaited(
                ref
                    .read(appLockControllerProvider.notifier)
                    .recoverFromRemovedDeviceSecurity(),
              ),
            ),
          ),
      ],
    );
  }
}
