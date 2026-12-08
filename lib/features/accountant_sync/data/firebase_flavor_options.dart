import 'package:deduzai/app/flavors.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Optional Firebase Emulator configuration injected via `--dart-define`.
class FirebaseEmulatorConfig {
  const FirebaseEmulatorConfig({
    required this.enabled,
    required this.host,
    this.authPort = 9099,
    this.firestorePort = 8080,
    this.storagePort = 9199,
    this.functionsPort = 5001,
  });

  factory FirebaseEmulatorConfig.fromEnvironment() {
    const enabled = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
    const rawHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    final defaultHost =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    return FirebaseEmulatorConfig(
      enabled: enabled,
      host: rawHost.isNotEmpty ? rawHost : defaultHost,
    );
  }

  final bool enabled;
  final String host;
  final int authPort;
  final int firestorePort;
  final int storagePort;
  final int functionsPort;
}

/// Resolves per-flavor [FirebaseOptions] with `--dart-define` overrides.
FirebaseOptions firebaseOptionsForFlavor(AppFlavor flavor) {
  const apiKeyOverride = String.fromEnvironment('FIREBASE_API_KEY');
  const appIdOverride = String.fromEnvironment('FIREBASE_APP_ID');
  const senderIdOverride = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  const projectIdOverride = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const bucketOverride = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  const iosClientIdOverride = String.fromEnvironment('FIREBASE_IOS_CLIENT_ID');

  final defaults = switch (flavor) {
    AppFlavor.dev => (
      apiKey: 'AIzaSyDemoDeduzaiDevKeyReplaceForRealProject',
      appId: defaultTargetPlatform == TargetPlatform.iOS
          ? '1:100000000001:ios:0000000000000001'
          : '1:100000000001:android:0000000000000001',
      senderId: '100000000001',
      projectId: 'demo-deduzai-dev',
      bucket: 'demo-deduzai-dev.firebasestorage.app',
      iosClientId: '000000000000-deduzaidev.apps.googleusercontent.com',
    ),
    AppFlavor.staging => (
      apiKey: 'AIzaSyDemoDeduzaiStagingKeyReplaceForRealProject',
      appId: defaultTargetPlatform == TargetPlatform.iOS
          ? '1:100000000002:ios:0000000000000002'
          : '1:100000000002:android:0000000000000002',
      senderId: '100000000002',
      projectId: 'deduzai-staging',
      bucket: 'deduzai-staging.firebasestorage.app',
      iosClientId: '000000000000-deduzaistaging.apps.googleusercontent.com',
    ),
    AppFlavor.prod => (
      apiKey: 'AIzaSyDemoDeduzaiProdKeyReplaceForRealProject',
      appId: defaultTargetPlatform == TargetPlatform.iOS
          ? '1:100000000003:ios:0000000000000003'
          : '1:100000000003:android:0000000000000003',
      senderId: '100000000003',
      projectId: 'deduzai-prod',
      bucket: 'deduzai-prod.firebasestorage.app',
      iosClientId: '000000000000-deduzaiprod.apps.googleusercontent.com',
    ),
  };

  return FirebaseOptions(
    apiKey: apiKeyOverride.isNotEmpty ? apiKeyOverride : defaults.apiKey,
    appId: appIdOverride.isNotEmpty ? appIdOverride : defaults.appId,
    messagingSenderId: senderIdOverride.isNotEmpty
        ? senderIdOverride
        : defaults.senderId,
    projectId: projectIdOverride.isNotEmpty
        ? projectIdOverride
        : defaults.projectId,
    storageBucket: bucketOverride.isNotEmpty ? bucketOverride : defaults.bucket,
    iosBundleId: 'br.com.skillo.deduzai',
    iosClientId: iosClientIdOverride.isNotEmpty
        ? iosClientIdOverride
        : defaults.iosClientId,
  );
}
