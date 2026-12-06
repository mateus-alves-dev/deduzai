import 'package:deduzai/core/config/app_legal_config.dart';

/// Supported UTM medium values for DeduzAí organic acquisition shares.
enum ShareUtmMedium {
  card('card'),
  invite('invite');

  const ShareUtmMedium(this.value);

  final String value;
}

/// Centralizes DeduzAí's user acquisition URLs, UTM builders, and share copy.
abstract final class AppGrowthConfig {
  /// Default web landing page shared in organic acquisition flows.
  static const String baseShareUrl = AppLegalConfig.websiteUrl;

  /// UTM source identifying shares originating from inside the app.
  static const String utmSource = 'app_share';

  /// Default UTM campaign for direct invitations sent from Settings.
  static const String inviteSettingsCampaign = 'invite_settings';

  /// Builds the fiscal-year UTM campaign identifier (e.g., `ir_2026`).
  static String fiscalYearCampaign(int fiscalYear) => 'ir_$fiscalYear';

  /// Mandatory disclaimer displayed whenever estimated savings are shown.
  static const String estimateDisclaimer =
      'Estimativa — não substitui o programa oficial da Receita Federal.';

  /// Subject line used when sharing direct app invitations.
  static const String inviteShareSubject =
      'DeduzAí — Organize seus gastos dedutíveis do IR';

  /// Builds a share [Uri] with deterministic UTM parameters.
  static Uri buildShareUri({
    required ShareUtmMedium medium,
    required String campaign,
    String baseUrl = baseShareUrl,
  }) {
    final uri = Uri.parse(baseUrl);
    final mergedQuery = Map<String, String>.from(uri.queryParameters)
      ..['utm_source'] = utmSource
      ..['utm_medium'] = medium.value
      ..['utm_campaign'] = campaign;
    return uri.replace(queryParameters: mergedQuery);
  }

  /// Builds a share URL string with deterministic UTM parameters.
  static String buildShareUrl({
    required ShareUtmMedium medium,
    required String campaign,
    String baseUrl = baseShareUrl,
  }) => buildShareUri(
    medium: medium,
    campaign: campaign,
    baseUrl: baseUrl,
  ).toString();

  /// Builds a privacy-safe Portuguese caption for sharing an IR card.
  static String buildCardShareCaption({
    required int fiscalYear,
    required int readinessScore,
    String baseUrl = baseShareUrl,
  }) {
    final shareUrl = buildShareUrl(
      medium: ShareUtmMedium.card,
      campaign: fiscalYearCampaign(fiscalYear),
      baseUrl: baseUrl,
    );
    return 'Já organizei meu IR $fiscalYear no DeduzAí '
        '($readinessScore% pronto para declarar)! '
        'Organize seus gastos dedutíveis o ano todo sem perder '
        'comprovantes: $shareUrl';
  }

  /// Builds a Portuguese invitation message for Settings "Indicar o DeduzAí".
  static String buildDirectInviteMessage({
    String baseUrl = baseShareUrl,
  }) {
    final shareUrl = buildShareUrl(
      medium: ShareUtmMedium.invite,
      campaign: inviteSettingsCampaign,
      baseUrl: baseUrl,
    );
    return 'Estou usando o DeduzAí para guardar comprovantes e organizar '
        'meus gastos dedutíveis do Imposto de Renda o ano todo, 100% no '
        'meu celular. Conheça: $shareUrl';
  }
}
