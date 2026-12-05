/// Centralizes DeduzAí's legal, LGPD/DPO contact, and public support
/// configuration shared across in-app legal screens.
///
/// IMPORTANT — Before submitting to Google Play Store or Apple App Store,
/// replace the placeholder contact email and public HTTPS URLs below with the
/// final monitored maintainer email and published site domain (for example,
/// GitHub Pages or a custom domain hosting `docs/site/`), and keep
/// `docs/site/*.html` synchronized.
abstract final class AppLegalConfig {
  /// Support and LGPD/DPO contact email displayed in in-app legal screens.
  ///
  /// Replace this placeholder with the final maintainer email before store
  /// submission.
  static const String supportEmail = 'suporte@deduzai.app';

  /// Public HTTPS URL for the Privacy Policy (`docs/site/privacy.html`).
  ///
  /// Required by Google Play Store and Apple App Store Connect.
  /// Replace this placeholder with the published URL before store submission.
  static const String privacyPolicyUrl = 'https://deduzai.app/privacy.html';

  /// Public HTTPS URL for the Support and FAQ page (`docs/site/support.html`).
  ///
  /// Required by Apple App Store Connect.
  /// Replace this placeholder with the published URL before store submission.
  static const String supportUrl = 'https://deduzai.app/support.html';

  /// Public HTTPS URL for the informational landing page (`docs/site/index.html`).
  ///
  /// Replace this placeholder with the published URL before store submission.
  static const String websiteUrl = 'https://deduzai.app';

  /// Human-readable revision date shown on in-app legal documents.
  static const String legalDocumentsUpdatedAt = 'dezembro de 2026';
}
