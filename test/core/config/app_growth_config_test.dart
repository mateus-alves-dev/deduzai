import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppGrowthConfig', () {
    test('uses AppLegalConfig.websiteUrl as default base share URL', () {
      expect(AppGrowthConfig.baseShareUrl, AppLegalConfig.websiteUrl);
    });

    test('buildShareUrl generates expected card UTM parameters', () {
      final url = AppGrowthConfig.buildShareUrl(
        medium: ShareUtmMedium.card,
        campaign: AppGrowthConfig.fiscalYearCampaign(2026),
      );
      final uri = Uri.parse(url);

      expect(uri.scheme, 'https');
      expect(uri.host, 'deduzai.app');
      expect(uri.queryParameters, {
        'utm_source': 'app_share',
        'utm_medium': 'card',
        'utm_campaign': 'ir_2026',
      });
    });

    test('buildShareUrl generates expected invite UTM parameters', () {
      final url = AppGrowthConfig.buildShareUrl(
        medium: ShareUtmMedium.invite,
        campaign: AppGrowthConfig.inviteSettingsCampaign,
      );
      final uri = Uri.parse(url);

      expect(uri.queryParameters, {
        'utm_source': 'app_share',
        'utm_medium': 'invite',
        'utm_campaign': 'invite_settings',
      });
    });

    test('buildShareUrl preserves existing baseUrl query parameters', () {
      final url = AppGrowthConfig.buildShareUrl(
        medium: ShareUtmMedium.card,
        campaign: 'ir_2025',
        baseUrl: 'https://example.com/lp?ref=hero',
      );
      final uri = Uri.parse(url);

      expect(uri.host, 'example.com');
      expect(uri.path, '/lp');
      expect(uri.queryParameters['ref'], 'hero');
      expect(uri.queryParameters['utm_source'], 'app_share');
      expect(uri.queryParameters['utm_medium'], 'card');
      expect(uri.queryParameters['utm_campaign'], 'ir_2025');
    });

    test('buildCardShareCaption includes year, score, and card UTM link', () {
      final caption = AppGrowthConfig.buildCardShareCaption(
        fiscalYear: 2026,
        readinessScore: 95,
      );

      expect(caption, contains('IR 2026'));
      expect(caption, contains('95%'));
      expect(caption, contains('utm_source=app_share'));
      expect(caption, contains('utm_medium=card'));
      expect(caption, contains('utm_campaign=ir_2026'));
      expect(caption, isNot(contains(r'R$')));
      expect(caption, isNot(contains('CPF')));
      expect(caption, isNot(contains('CNPJ')));
    });

    test(
      'buildDirectInviteMessage includes Portuguese invite and UTM link',
      () {
      final message = AppGrowthConfig.buildDirectInviteMessage();

      expect(message, contains('DeduzAí'));
      expect(message, contains('utm_source=app_share'));
      expect(message, contains('utm_medium=invite'));
      expect(message, contains('utm_campaign=invite_settings'));
    });
  });
}
