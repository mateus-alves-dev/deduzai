// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dossier_export_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dossierExportService)
final dossierExportServiceProvider = DossierExportServiceProvider._();

final class DossierExportServiceProvider
    extends
        $FunctionalProvider<
          DossierExportService,
          DossierExportService,
          DossierExportService
        >
    with $Provider<DossierExportService> {
  DossierExportServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dossierExportServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dossierExportServiceHash();

  @$internal
  @override
  $ProviderElement<DossierExportService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DossierExportService create(Ref ref) {
    return dossierExportService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DossierExportService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DossierExportService>(value),
    );
  }
}

String _$dossierExportServiceHash() =>
    r'464e14afaa56b629e2106fe7927e1a285e387507';
