// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(backupService)
final backupServiceProvider = BackupServiceProvider._();

final class BackupServiceProvider
    extends $FunctionalProvider<BackupService, BackupService, BackupService>
    with $Provider<BackupService> {
  BackupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupServiceHash();

  @$internal
  @override
  $ProviderElement<BackupService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupService create(Ref ref) {
    return backupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupService>(value),
    );
  }
}

String _$backupServiceHash() => r'6bb86cdce156245d028af61fa8c24d5dc50fb5aa';

@ProviderFor(backupShareAdapter)
final backupShareAdapterProvider = BackupShareAdapterProvider._();

final class BackupShareAdapterProvider
    extends
        $FunctionalProvider<
          BackupShareAdapter,
          BackupShareAdapter,
          BackupShareAdapter
        >
    with $Provider<BackupShareAdapter> {
  BackupShareAdapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupShareAdapterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupShareAdapterHash();

  @$internal
  @override
  $ProviderElement<BackupShareAdapter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackupShareAdapter create(Ref ref) {
    return backupShareAdapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupShareAdapter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupShareAdapter>(value),
    );
  }
}

String _$backupShareAdapterHash() =>
    r'093e48b17b0992cb66a70225f8447e942eec19b3';

@ProviderFor(backupFilePickerAdapter)
final backupFilePickerAdapterProvider = BackupFilePickerAdapterProvider._();

final class BackupFilePickerAdapterProvider
    extends
        $FunctionalProvider<
          BackupFilePickerAdapter,
          BackupFilePickerAdapter,
          BackupFilePickerAdapter
        >
    with $Provider<BackupFilePickerAdapter> {
  BackupFilePickerAdapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupFilePickerAdapterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupFilePickerAdapterHash();

  @$internal
  @override
  $ProviderElement<BackupFilePickerAdapter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackupFilePickerAdapter create(Ref ref) {
    return backupFilePickerAdapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupFilePickerAdapter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupFilePickerAdapter>(value),
    );
  }
}

String _$backupFilePickerAdapterHash() =>
    r'8b911eaff79a75569cdb4a55b0525dce65e8be57';

/// Reads the persisted last backup timestamp from `app_settings`
/// (`last_backup_at`).

@ProviderFor(lastBackupAt)
final lastBackupAtProvider = LastBackupAtProvider._();

/// Reads the persisted last backup timestamp from `app_settings`
/// (`last_backup_at`).

final class LastBackupAtProvider
    extends
        $FunctionalProvider<
          AsyncValue<DateTime?>,
          DateTime?,
          FutureOr<DateTime?>
        >
    with $FutureModifier<DateTime?>, $FutureProvider<DateTime?> {
  /// Reads the persisted last backup timestamp from `app_settings`
  /// (`last_backup_at`).
  LastBackupAtProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastBackupAtProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastBackupAtHash();

  @$internal
  @override
  $FutureProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime?> create(Ref ref) {
    return lastBackupAt(ref);
  }
}

String _$lastBackupAtHash() => r'a1fc4ad417be10d9085f84be88ef2467daf7eec7';

/// Coordinates backup creation/sharing and rollback-safe backup restoration,
/// refreshing Riverpod state and rescheduling notifications upon commit.

@ProviderFor(BackupController)
final backupControllerProvider = BackupControllerProvider._();

/// Coordinates backup creation/sharing and rollback-safe backup restoration,
/// refreshing Riverpod state and rescheduling notifications upon commit.
final class BackupControllerProvider
    extends $NotifierProvider<BackupController, BackupOperationState> {
  /// Coordinates backup creation/sharing and rollback-safe backup restoration,
  /// refreshing Riverpod state and rescheduling notifications upon commit.
  BackupControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupControllerHash();

  @$internal
  @override
  BackupController create() => BackupController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupOperationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupOperationState>(value),
    );
  }
}

String _$backupControllerHash() => r'eae74402f6cfcac2dd3d1ef73261e71d9d2d8fb5';

/// Coordinates backup creation/sharing and rollback-safe backup restoration,
/// refreshing Riverpod state and rescheduling notifications upon commit.

abstract class _$BackupController extends $Notifier<BackupOperationState> {
  BackupOperationState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<BackupOperationState, BackupOperationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BackupOperationState, BackupOperationState>,
              BackupOperationState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
