import 'package:deduzai/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic tokens for DeduzAí's Extrato Moderno visual system.
///
/// Use `context.deduzaiColors` to access adaptive surfaces, hairline borders,
/// fiscal hero colors, and receipt-verification badge tones in light & dark.
@immutable
class DeduzaiThemeExtension extends ThemeExtension<DeduzaiThemeExtension> {
  const DeduzaiThemeExtension({
    required this.heroSurface,
    required this.heroOnSurface,
    required this.heroMuted,
    required this.heroCardSurface,
    required this.heroCardBorder,
    required this.heroProgressFill,
    required this.heroProgressTrack,
    required this.ledgerSurface,
    required this.ledgerBorder,
    required this.ledgerDivider,
    required this.badgeSuccessBg,
    required this.badgeSuccessFg,
    required this.badgeWarningBg,
    required this.badgeWarningFg,
    required this.badgeErrorBg,
    required this.badgeErrorFg,
  });

  final Color heroSurface;
  final Color heroOnSurface;
  final Color heroMuted;
  final Color heroCardSurface;
  final Color heroCardBorder;
  final Color heroProgressFill;
  final Color heroProgressTrack;
  final Color ledgerSurface;
  final Color ledgerBorder;
  final Color ledgerDivider;
  final Color badgeSuccessBg;
  final Color badgeSuccessFg;
  final Color badgeWarningBg;
  final Color badgeWarningFg;
  final Color badgeErrorBg;
  final Color badgeErrorFg;

  static const light = DeduzaiThemeExtension(
    heroSurface: AppColors.secondary,
    heroOnSurface: Color(0xFFFFFFFF),
    heroMuted: Color(0xFF94A3B8),
    heroCardSurface: Color(0x14FFFFFF),
    heroCardBorder: Color(0x20FFFFFF),
    heroProgressFill: AppColors.primaryLight,
    heroProgressTrack: Color(0x29FFFFFF),
    ledgerSurface: AppColors.surfaceLight,
    ledgerBorder: AppColors.borderLight,
    ledgerDivider: AppColors.dividerLight,
    badgeSuccessBg: AppColors.successBgLight,
    badgeSuccessFg: AppColors.success,
    badgeWarningBg: AppColors.warningBgLight,
    badgeWarningFg: AppColors.warning,
    badgeErrorBg: AppColors.errorBgLight,
    badgeErrorFg: AppColors.error,
  );

  static const dark = DeduzaiThemeExtension(
    heroSurface: AppColors.heroDark,
    heroOnSurface: Color(0xFFF8FAFC),
    heroMuted: Color(0xFF94A3B8),
    heroCardSurface: Color(0x14FFFFFF),
    heroCardBorder: Color(0x22FFFFFF),
    heroProgressFill: AppColors.primaryLight,
    heroProgressTrack: Color(0x29FFFFFF),
    ledgerSurface: AppColors.surfaceDark,
    ledgerBorder: AppColors.borderDark,
    ledgerDivider: AppColors.dividerDark,
    badgeSuccessBg: AppColors.successBgDark,
    badgeSuccessFg: AppColors.successDark,
    badgeWarningBg: AppColors.warningBgDark,
    badgeWarningFg: AppColors.warningDark,
    badgeErrorBg: AppColors.errorBgDark,
    badgeErrorFg: AppColors.errorDark,
  );

  @override
  DeduzaiThemeExtension copyWith({
    Color? heroSurface,
    Color? heroOnSurface,
    Color? heroMuted,
    Color? heroCardSurface,
    Color? heroCardBorder,
    Color? heroProgressFill,
    Color? heroProgressTrack,
    Color? ledgerSurface,
    Color? ledgerBorder,
    Color? ledgerDivider,
    Color? badgeSuccessBg,
    Color? badgeSuccessFg,
    Color? badgeWarningBg,
    Color? badgeWarningFg,
    Color? badgeErrorBg,
    Color? badgeErrorFg,
  }) {
    return DeduzaiThemeExtension(
      heroSurface: heroSurface ?? this.heroSurface,
      heroOnSurface: heroOnSurface ?? this.heroOnSurface,
      heroMuted: heroMuted ?? this.heroMuted,
      heroCardSurface: heroCardSurface ?? this.heroCardSurface,
      heroCardBorder: heroCardBorder ?? this.heroCardBorder,
      heroProgressFill: heroProgressFill ?? this.heroProgressFill,
      heroProgressTrack: heroProgressTrack ?? this.heroProgressTrack,
      ledgerSurface: ledgerSurface ?? this.ledgerSurface,
      ledgerBorder: ledgerBorder ?? this.ledgerBorder,
      ledgerDivider: ledgerDivider ?? this.ledgerDivider,
      badgeSuccessBg: badgeSuccessBg ?? this.badgeSuccessBg,
      badgeSuccessFg: badgeSuccessFg ?? this.badgeSuccessFg,
      badgeWarningBg: badgeWarningBg ?? this.badgeWarningBg,
      badgeWarningFg: badgeWarningFg ?? this.badgeWarningFg,
      badgeErrorBg: badgeErrorBg ?? this.badgeErrorBg,
      badgeErrorFg: badgeErrorFg ?? this.badgeErrorFg,
    );
  }

  @override
  DeduzaiThemeExtension lerp(
    covariant ThemeExtension<DeduzaiThemeExtension>? other,
    double t,
  ) {
    if (other is! DeduzaiThemeExtension) return this;
    return DeduzaiThemeExtension(
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroOnSurface: Color.lerp(heroOnSurface, other.heroOnSurface, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroCardSurface: Color.lerp(heroCardSurface, other.heroCardSurface, t)!,
      heroCardBorder: Color.lerp(heroCardBorder, other.heroCardBorder, t)!,
      heroProgressFill:
          Color.lerp(heroProgressFill, other.heroProgressFill, t)!,
      heroProgressTrack:
          Color.lerp(heroProgressTrack, other.heroProgressTrack, t)!,
      ledgerSurface: Color.lerp(ledgerSurface, other.ledgerSurface, t)!,
      ledgerBorder: Color.lerp(ledgerBorder, other.ledgerBorder, t)!,
      ledgerDivider: Color.lerp(ledgerDivider, other.ledgerDivider, t)!,
      badgeSuccessBg: Color.lerp(badgeSuccessBg, other.badgeSuccessBg, t)!,
      badgeSuccessFg: Color.lerp(badgeSuccessFg, other.badgeSuccessFg, t)!,
      badgeWarningBg: Color.lerp(badgeWarningBg, other.badgeWarningBg, t)!,
      badgeWarningFg: Color.lerp(badgeWarningFg, other.badgeWarningFg, t)!,
      badgeErrorBg: Color.lerp(badgeErrorBg, other.badgeErrorBg, t)!,
      badgeErrorFg: Color.lerp(badgeErrorFg, other.badgeErrorFg, t)!,
    );
  }
}

extension DeduzaiThemeContext on BuildContext {
  DeduzaiThemeExtension get deduzaiColors =>
      Theme.of(this).extension<DeduzaiThemeExtension>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? DeduzaiThemeExtension.dark
          : DeduzaiThemeExtension.light);
}
