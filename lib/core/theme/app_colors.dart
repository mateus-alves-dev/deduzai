import 'dart:ui';

/// Extrato Moderno color palette for DeduzAí.
///
/// Built around cool porcelain grounds, deep slate-navy fiscal headers,
/// petrol-teal interactive actions, and clear semantic verification states.
abstract final class AppColors {
  // Primary — petrol-teal interactive tint
  static const primary = Color(0xFF0B6E75);
  static const primaryLight = Color(0xFF2DD4BF);
  static const primaryDark = Color(0xFF08545A);
  static const primaryContainer = Color(0xFFE6F4F5);
  static const primaryContainerDark = Color(0xFF103A3F);

  // Secondary — deep slate-navy fiscal anchor
  static const secondary = Color(0xFF0F1D2E);
  static const secondaryLight = Color(0xFF1E324B);

  // Light surfaces & neutrals
  static const groundLight = Color(0xFFF6F8FA);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceSubtleLight = Color(0xFFF0F4F8);
  static const borderLight = Color(0xFFE2E8F0);
  static const dividerLight = Color(0xFFEEF2F6);
  static const inkPrimaryLight = Color(0xFF0F1D2E);
  static const inkSecondaryLight = Color(0xFF526477);
  static const inkMutedLight = Color(0xFF64748B);

  // Dark surfaces & neutrals
  static const groundDark = Color(0xFF0B121B);
  static const surfaceDark = Color(0xFF121C29);
  static const surfaceSubtleDark = Color(0xFF182536);
  static const heroDark = Color(0xFF152436);
  static const borderDark = Color(0xFF223042);
  static const dividerDark = Color(0xFF1C2939);
  static const inkPrimaryDark = Color(0xFFF1F5F9);
  static const inkSecondaryDark = Color(0xFF94A3B8);
  static const inkMutedDark = Color(0xFF64748B);

  // Semantic — Light
  static const error = Color(0xFFDC2626);
  static const errorBgLight = Color(0xFFFEF2F2);
  static const warning = Color(0xFFB45309);
  static const warningBgLight = Color(0xFFFEF3C7);
  static const success = Color(0xFF15803D);
  static const successBgLight = Color(0xFFECFDF5);

  // Semantic — Dark
  static const errorDark = Color(0xFFF87171);
  static const errorBgDark = Color(0xFF331416);
  static const warningDark = Color(0xFFFBBF24);
  static const warningBgDark = Color(0xFF2D210B);
  static const successDark = Color(0xFF4ADE80);
  static const successBgDark = Color(0xFF0D2B1D);

  // Category colors (refined high-legibility palette)
  static const categorySaude = Color(0xFFDC2626);
  static const categoryEducacao = Color(0xFF2563EB);
  static const categoryPensao = Color(0xFF7C3AED);
  static const categoryPrevidencia = Color(0xFF16A34A);
  static const categoryDependentes = Color(0xFF475569);
  static const categoryPrevidenciaSocial = Color(0xFF0D9488);
  static const categoryDoacoes = Color(0xFFD97706);
  static const categoryLivroCaixa = Color(0xFF4F46E5);
}
