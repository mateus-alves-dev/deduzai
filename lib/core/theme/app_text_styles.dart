import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const fontFamily = 'Inter';

  static const _baseStyle = TextStyle(fontFamily: fontFamily);

  static const tabularFeatures = [FontFeature.tabularFigures()];

  static final TextStyle headlineLarge = _baseStyle.copyWith(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.2,
  );

  static final TextStyle headlineMedium = _baseStyle.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
  );

  static final TextStyle titleLarge = _baseStyle.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.28,
  );

  static final TextStyle titleMedium = _baseStyle.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.4,
  );

  /// Primary currency/amount display with tabular figures.
  static final TextStyle amountDisplay = _baseStyle.copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.7,
    height: 1.15,
    fontFeatures: tabularFeatures,
  );

  /// Compact row-level currency amount with tabular figures.
  static final TextStyle amountRow = _baseStyle.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.3,
    fontFeatures: tabularFeatures,
  );

  static final TextStyle bodyLarge = _baseStyle.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.48,
  );

  static final TextStyle bodyMedium = _baseStyle.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.43,
  );

  static final TextStyle labelMedium = _baseStyle.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.33,
  );

  static final TextStyle sectionLabel = _baseStyle.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    height: 1.33,
  );
}
