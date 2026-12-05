// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_data_erasure_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(localDataErasureService)
final localDataErasureServiceProvider = LocalDataErasureServiceProvider._();

final class LocalDataErasureServiceProvider
    extends
        $FunctionalProvider<
          LocalDataErasureService,
          LocalDataErasureService,
          LocalDataErasureService
        >
    with $Provider<LocalDataErasureService> {
  LocalDataErasureServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localDataErasureServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localDataErasureServiceHash();

  @$internal
  @override
  $ProviderElement<LocalDataErasureService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalDataErasureService create(Ref ref) {
    return localDataErasureService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalDataErasureService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalDataErasureService>(value),
    );
  }
}

String _$localDataErasureServiceHash() =>
    r'733b38958efcb1c4eb8d55cc92247e02e261c1eb';
