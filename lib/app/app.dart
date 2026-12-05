import 'package:deduzai/app/router.dart';
import 'package:deduzai/app/widgets/share_intake_coordinator.dart';
import 'package:deduzai/core/theme/app_theme.dart';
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
        child: ShareIntakeCoordinator(router: router, child: child!),
      ),
    );
  }
}
