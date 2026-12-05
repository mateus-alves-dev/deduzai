// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(initialAppLockConfig)
final initialAppLockConfigProvider = InitialAppLockConfigProvider._();

final class InitialAppLockConfigProvider
    extends
        $FunctionalProvider<
          InitialAppLockConfig,
          InitialAppLockConfig,
          InitialAppLockConfig
        >
    with $Provider<InitialAppLockConfig> {
  InitialAppLockConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialAppLockConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialAppLockConfigHash();

  @$internal
  @override
  $ProviderElement<InitialAppLockConfig> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InitialAppLockConfig create(Ref ref) {
    return initialAppLockConfig(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InitialAppLockConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InitialAppLockConfig>(value),
    );
  }
}

String _$initialAppLockConfigHash() =>
    r'd9105cef76682338972248dcdaa56a0807dc8ef9';

@ProviderFor(appLockClock)
final appLockClockProvider = AppLockClockProvider._();

final class AppLockClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  AppLockClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return appLockClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$appLockClockHash() => r'41bfbf68fae8f2e3341a1494506bdb6a4b20a5fa';

/// Manages biometric/device-credential app lock state, persistence, grace-period
/// re-locking on lifecycle transitions, and lockout/recovery flows.

@ProviderFor(AppLockController)
final appLockControllerProvider = AppLockControllerProvider._();

/// Manages biometric/device-credential app lock state, persistence, grace-period
/// re-locking on lifecycle transitions, and lockout/recovery flows.
final class AppLockControllerProvider
    extends $NotifierProvider<AppLockController, AppLockState> {
  /// Manages biometric/device-credential app lock state, persistence, grace-period
  /// re-locking on lifecycle transitions, and lockout/recovery flows.
  AppLockControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockControllerHash();

  @$internal
  @override
  AppLockController create() => AppLockController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockState>(value),
    );
  }
}

String _$appLockControllerHash() => r'1582d3bcf97ea0978173a7117761b652ac23a35f';

/// Manages biometric/device-credential app lock state, persistence, grace-period
/// re-locking on lifecycle transitions, and lockout/recovery flows.

abstract class _$AppLockController extends $Notifier<AppLockState> {
  AppLockState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AppLockState, AppLockState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppLockState, AppLockState>,
              AppLockState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
