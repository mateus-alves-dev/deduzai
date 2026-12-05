import 'package:deduzai/core/theme/app_colors.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static TextTheme _buildTextTheme(Color primaryInk, Color secondaryInk) {
    return TextTheme(
      headlineLarge: AppTextStyles.headlineLarge.copyWith(color: primaryInk),
      headlineMedium: AppTextStyles.headlineMedium.copyWith(color: primaryInk),
      titleLarge: AppTextStyles.titleLarge.copyWith(color: primaryInk),
      titleMedium: AppTextStyles.titleMedium.copyWith(color: primaryInk),
      titleSmall: AppTextStyles.bodyMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: primaryInk,
      ),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(color: primaryInk),
      bodyMedium: AppTextStyles.bodyMedium.copyWith(color: primaryInk),
      bodySmall: AppTextStyles.labelMedium.copyWith(
        fontWeight: FontWeight.w400,
        color: secondaryInk,
      ),
      labelLarge: AppTextStyles.bodyMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: primaryInk,
      ),
      labelMedium: AppTextStyles.labelMedium.copyWith(color: secondaryInk),
      labelSmall: AppTextStyles.labelMedium.copyWith(
        fontSize: 11,
        color: secondaryInk,
      ),
    );
  }

  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.surfaceSubtleLight,
      onSecondaryContainer: AppColors.inkPrimaryLight,
      tertiary: AppColors.success,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.successBgLight,
      onTertiaryContainer: AppColors.success,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorBgLight,
      onErrorContainer: AppColors.error,
      surface: AppColors.surfaceLight,
      onSurface: AppColors.inkPrimaryLight,
      surfaceContainerLowest: AppColors.surfaceLight,
      surfaceContainerLow: AppColors.surfaceLight,
      surfaceContainer: AppColors.groundLight,
      surfaceContainerHigh: AppColors.surfaceSubtleLight,
      surfaceContainerHighest: AppColors.borderLight,
      onSurfaceVariant: AppColors.inkSecondaryLight,
      outline: AppColors.inkMutedLight,
      outlineVariant: AppColors.borderLight,
      shadow: Color(0x140F1D2E),
      scrim: Color(0x660F1D2E),
      inverseSurface: AppColors.secondary,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.primaryLight,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.groundLight,
      extension: DeduzaiThemeExtension.light,
      primaryInk: AppColors.inkPrimaryLight,
      secondaryInk: AppColors.inkSecondaryLight,
      borderColor: AppColors.borderLight,
      surfaceColor: AppColors.surfaceLight,
      inputFillColor: AppColors.surfaceLight,
    );
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.primaryLight,
      onPrimary: Color(0xFF042F2E),
      primaryContainer: AppColors.primaryContainerDark,
      onPrimaryContainer: Color(0xFF99F6E4),
      secondary: Color(0xFFCBD5E1),
      onSecondary: AppColors.secondary,
      secondaryContainer: AppColors.surfaceSubtleDark,
      onSecondaryContainer: AppColors.inkPrimaryDark,
      tertiary: AppColors.successDark,
      onTertiary: Color(0xFF052E16),
      tertiaryContainer: AppColors.successBgDark,
      onTertiaryContainer: AppColors.successDark,
      error: AppColors.errorDark,
      onError: Color(0xFF450A0A),
      errorContainer: AppColors.errorBgDark,
      onErrorContainer: AppColors.errorDark,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.inkPrimaryDark,
      surfaceContainerLowest: AppColors.groundDark,
      surfaceContainerLow: AppColors.surfaceDark,
      surfaceContainer: AppColors.surfaceSubtleDark,
      surfaceContainerHigh: Color(0xFF1E2D40),
      surfaceContainerHighest: AppColors.borderDark,
      onSurfaceVariant: AppColors.inkSecondaryDark,
      outline: AppColors.inkMutedDark,
      outlineVariant: AppColors.borderDark,
      shadow: Color(0x40000000),
      scrim: Color(0x99000000),
      inverseSurface: AppColors.inkPrimaryDark,
      onInverseSurface: AppColors.groundDark,
      inversePrimary: AppColors.primary,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.groundDark,
      extension: DeduzaiThemeExtension.dark,
      primaryInk: AppColors.inkPrimaryDark,
      secondaryInk: AppColors.inkSecondaryDark,
      borderColor: AppColors.borderDark,
      surfaceColor: AppColors.surfaceDark,
      inputFillColor: AppColors.surfaceDark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required DeduzaiThemeExtension extension,
    required Color primaryInk,
    required Color secondaryInk,
    required Color borderColor,
    required Color surfaceColor,
    required Color inputFillColor,
  }) {
    final textTheme = _buildTextTheme(primaryInk, secondaryInk);

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      textTheme: textTheme,
      extensions: [extension],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        backgroundColor: surfaceColor,
        foregroundColor: primaryInk,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: extension.ledgerDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: borderColor),
          backgroundColor: surfaceColor,
          foregroundColor: primaryInk,
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          side: WidgetStateProperty.all(BorderSide(color: borderColor)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: BorderSide(color: borderColor),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: borderColor,
        labelColor: colorScheme.primary,
        unselectedLabelColor: secondaryInk,
        labelStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        contentTextStyle: const TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          color: Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        iconColor: secondaryInk,
      ),
    );
  }
}
