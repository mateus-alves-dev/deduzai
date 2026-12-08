import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:deduzai/app/flavors.dart';
import 'package:deduzai/features/accountant_sync/data/firebase_flavor_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Lazily initializes Firebase only when an accountant-linked or
/// linking-initiated cloud flow executes.
///
/// Unlinked organic launches never trigger [ensureInitialized], ensuring zero
/// startup Firebase SDK initialization or network activity.
class LazyFirebaseInitializer {
  LazyFirebaseInitializer({
    FirebaseEmulatorConfig? emulatorConfig,
  }) : _emulatorConfig =
           emulatorConfig ?? FirebaseEmulatorConfig.fromEnvironment();

  static const String functionsRegion = 'southamerica-east1';

  final FirebaseEmulatorConfig _emulatorConfig;
  Future<FirebaseApp>? _initializing;
  FirebaseApp? _app;

  static bool _globalInitializedFlag = false;

  /// Whether Firebase initialization has been triggered in this process.
  bool get isInitialized => _app != null || _globalInitializedFlag;

  /// Exposed for offline regression tests asserting zero Firebase startup
  /// calls.
  @visibleForTesting
  static bool get hasEverInitialized => _globalInitializedFlag;

  @visibleForTesting
  static void resetForTesting() {
    _globalInitializedFlag = false;
  }

  /// Idempotently initializes the default [FirebaseApp] for [flavor] and wires
  /// emulator endpoints when `USE_FIREBASE_EMULATOR=true`.
  Future<FirebaseApp> ensureInitialized(AppFlavor flavor) {
    if (_app != null) {
      return Future.value(_app);
    }
    return _initializing ??= _initializeInternal(flavor);
  }

  Future<FirebaseApp> _initializeInternal(AppFlavor flavor) async {
    try {
      final FirebaseApp app;
      if (Firebase.apps.isNotEmpty) {
        app = Firebase.app();
      } else {
        app = await Firebase.initializeApp(
          options: firebaseOptionsForFlavor(flavor),
        );
      }

      if (_emulatorConfig.enabled) {
        final host = _emulatorConfig.host;
        await FirebaseAuth.instanceFor(
          app: app,
        ).useAuthEmulator(host, _emulatorConfig.authPort);
        FirebaseFirestore.instanceFor(
          app: app,
        ).useFirestoreEmulator(host, _emulatorConfig.firestorePort);
        await FirebaseStorage.instanceFor(
          app: app,
        ).useStorageEmulator(host, _emulatorConfig.storagePort);
        FirebaseFunctions.instanceFor(
          app: app,
          region: functionsRegion,
        ).useFunctionsEmulator(host, _emulatorConfig.functionsPort);
      }

      _app = app;
      _globalInitializedFlag = true;
      return app;
    } on Object {
      _initializing = null;
      rethrow;
    }
  }
}
