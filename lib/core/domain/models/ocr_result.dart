import 'package:freezed_annotation/freezed_annotation.dart';

part 'ocr_result.freezed.dart';

enum OcrStatus {
  /// The extraction found the expected fields for this receipt format.
  success,

  /// Some fields extracted but not all key fields.
  partial,

  /// No fields could be extracted.
  failure,
}

@freezed
abstract class OcrResult with _$OcrResult {
  const factory OcrResult({
    required OcrStatus status,

    /// Path to the receipt saved on disk.
    required String imagePath,

    @Default('image/jpeg') String mimeType,
    String? originalFileName,
    @Default(false) bool fromImport,

    /// Extracted amount in centavos.
    int? valor,

    /// Extracted expense date.
    DateTime? data,

    /// Extracted CNPJ (digits only, 14 chars).
    String? cnpj,

    /// Extracted issuer name / beneficiário.
    String? beneficiario,
  }) = _OcrResult;

  const OcrResult._();

  bool get isPdf => mimeType == 'application/pdf';
}
