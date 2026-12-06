import 'package:freezed_annotation/freezed_annotation.dart';

part 'share_card_data.freezed.dart';

/// Output aspect ratios supported for shareable IR cards.
enum ShareCardFormat {
  square,
  stories;

  String get label => switch (this) {
    ShareCardFormat.square => 'Quadrado (1:1)',
    ShareCardFormat.stories => 'Stories (9:16)',
  };

  String get fileSuffix => switch (this) {
    ShareCardFormat.square => 'square',
    ShareCardFormat.stories => 'stories',
  };

  double get logicalWidth => 360;

  double get logicalHeight => switch (this) {
    ShareCardFormat.square => 360,
    ShareCardFormat.stories => 640,
  };

  double get aspectRatio => logicalWidth / logicalHeight;
}

/// Privacy-safe milestone summary rendered on a shareable IR card.
///
/// Structurally omits CPF, CNPJ, gross annual income, dependents, provider
/// names, and itemized expenses to uphold LGPD privacy-by-default.
@freezed
abstract class ShareCardData with _$ShareCardData {
  const factory ShareCardData({
    required int fiscalYear,
    required int readinessScore,
    required int organizedReceiptsCount,
    required int activeCategoriesCount,
    int? estimatedSavingsInCents,
    @Default(false) bool showEstimatedSavings,
    @Default(ShareCardFormat.square) ShareCardFormat format,
  }) = _ShareCardData;

  const ShareCardData._();

  /// Whether a positive simulated savings figure is available to opt in.
  bool get canShowEstimatedSavings =>
      estimatedSavingsInCents != null && estimatedSavingsInCents! > 0;

  /// Whether estimated savings should actually be shown on the card.
  bool get isShowingEstimatedSavings =>
      showEstimatedSavings && canShowEstimatedSavings;
}
