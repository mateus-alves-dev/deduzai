// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pdf_receipt_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pdfReceiptService)
final pdfReceiptServiceProvider = PdfReceiptServiceProvider._();

final class PdfReceiptServiceProvider
    extends
        $FunctionalProvider<
          PdfReceiptService,
          PdfReceiptService,
          PdfReceiptService
        >
    with $Provider<PdfReceiptService> {
  PdfReceiptServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pdfReceiptServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pdfReceiptServiceHash();

  @$internal
  @override
  $ProviderElement<PdfReceiptService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PdfReceiptService create(Ref ref) {
    return pdfReceiptService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PdfReceiptService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PdfReceiptService>(value),
    );
  }
}

String _$pdfReceiptServiceHash() => r'3e0cf91346c262d4453b778e5e42ce8a3d3e86dc';
