import 'dart:io';

import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Directory _resolveRepoRoot() {
  var dir = Directory.current.absolute;
  while (true) {
    final pubspec = File(p.join(dir.path, 'pubspec.yaml'));
    if (pubspec.existsSync()) {
      return dir;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError(
        'Could not locate repository root from ${Directory.current.path}',
      );
    }
    dir = parent;
  }
}

String _htmlVisibleText(String html) {
  return html
      .replaceAll(
        RegExp(r'<style\b[^>]*>[\s\S]*?</style>', caseSensitive: false),
        ' ',
      )
      .replaceAll(
        RegExp(r'<script\b[^>]*>[\s\S]*?</script>', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp('<[^>]+>'), ' ')
      .replaceAll('&gt;', '>')
      .replaceAll('&lt;', '<')
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

void main() {
  final repoRoot = _resolveRepoRoot();

  group('LGPD & static site copy parity', () {
    testWidgets(
      'PrivacyPolicyScreen, privacy.html, and support.html disclose identical '
      'hybrid cloud sync, LGPD roles, and deletion controls',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 12000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const MaterialApp(home: PrivacyPolicyScreen()),
        );
        await tester.pumpAndSettle();

        final inAppText = tester
            .widgetList<Text>(find.byType(Text))
            .map(
              (widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '',
            )
            .join('\n');

        final privacyHtml = File(
          p.join(repoRoot.path, 'docs', 'site', 'privacy.html'),
        ).readAsStringSync();
        final supportHtml = File(
          p.join(repoRoot.path, 'docs', 'site', 'support.html'),
        ).readAsStringSync();

        final privacyText = _htmlVisibleText(privacyHtml);
        final supportText = _htmlVisibleText(supportHtml);

        const requiredTerms = [
          'southamerica-east1',
          'Controlador',
          'Operador',
          'Excluir conta na nuvem',
          'Desconectar contador',
          'Apagar todos os dados',
          'brasilapi.com.br',
          '14 dígitos',
          'dados pessoais sensíveis',
          'saúde',
          AppLegalConfig.supportEmail,
        ];

        for (final term in requiredTerms) {
          expect(
            inAppText,
            contains(term),
            reason: 'PrivacyPolicyScreen missing "$term"',
          );
          expect(
            privacyText,
            contains(term),
            reason: 'docs/site/privacy.html missing "$term"',
          );
          expect(
            supportText,
            contains(term),
            reason: 'docs/site/support.html missing "$term"',
          );
        }

        expect(
          supportHtml,
          contains('id="exclusao-conta-nuvem"'),
          reason: 'support.html must expose #exclusao-conta-nuvem anchor',
        );
      },
    );

    test('docs/site/ relative links resolve and pages are self-contained', () {
      final siteDir = Directory(p.join(repoRoot.path, 'docs', 'site'));
      final htmlFiles = siteDir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.html'))
          .toList();

      expect(htmlFiles, isNotEmpty);

      final attrPattern = RegExp(
        r'''(?:href|src)\s*=\s*"([^"]+)"''',
        caseSensitive: false,
      );

      for (final file in htmlFiles) {
        final content = file.readAsStringSync();
        final fileName = p.basename(file.path);

        if (fileName == 'privacy.html' || fileName == 'support.html') {
          expect(
            RegExp(
              r'''<(?:script|link)\b[^>]*(?:src|href)\s*=\s*"https?://''',
              caseSensitive: false,
            ).hasMatch(content),
            isFalse,
            reason:
                '$fileName should be self-contained with no external assets',
          );
        }

        for (final match in attrPattern.allMatches(content)) {
          final target = match.group(1)!;
          if (target.startsWith('http://') ||
              target.startsWith('https://') ||
              target.startsWith('mailto:')) {
            continue;
          }

          if (target.startsWith('#')) {
            final anchor = target.substring(1);
            expect(
              content,
              contains('id="$anchor"'),
              reason: '$fileName has broken same-page anchor #$anchor',
            );
            continue;
          }

          final hashIndex = target.indexOf('#');
          final pathPart = hashIndex >= 0
              ? target.substring(0, hashIndex)
              : target;
          final queryIndex = pathPart.indexOf('?');
          final cleanPath = queryIndex >= 0
              ? pathPart.substring(0, queryIndex)
              : pathPart;

          final resolvedFile = File(p.join(siteDir.path, cleanPath));
          expect(
            resolvedFile.existsSync(),
            isTrue,
            reason: '$fileName links to missing relative target "$target"',
          );

          if (hashIndex >= 0) {
            final anchor = target.substring(hashIndex + 1);
            expect(
              resolvedFile.readAsStringSync(),
              contains('id="$anchor"'),
              reason: '$fileName links to missing anchor "$target"',
            );
          }
        }
      }
    });
  });

  group('iOS Privacy Manifest & Play Store Data Safety parity', () {
    test('ios/Runner/PrivacyInfo.xcprivacy declares non-tracking and '
        'conditional collected data types', () {
      final manifest = File(
        p.join(repoRoot.path, 'ios', 'Runner', 'PrivacyInfo.xcprivacy'),
      ).readAsStringSync();

      expect(
        RegExp(
          r'<key>NSPrivacyTracking</key>\s*<false/>',
        ).hasMatch(manifest),
        isTrue,
      );
      expect(
        RegExp(
          r'<key>NSPrivacyTrackingDomains</key>\s*<array/>',
        ).hasMatch(manifest),
        isTrue,
      );
      expect(
        RegExp(
          r'<key>NSPrivacyCollectedDataTypes</key>\s*<array>\s*<dict>',
        ).hasMatch(manifest),
        isTrue,
      );
      expect(
        RegExp(
          r'<key>NSPrivacyCollectedDataTypeTracking</key>\s*<true/>',
        ).hasMatch(manifest),
        isFalse,
      );

      const expectedDataTypes = [
        'NSPrivacyCollectedDataTypeEmailAddress',
        'NSPrivacyCollectedDataTypeUserID',
        'NSPrivacyCollectedDataTypeOtherFinancialInfo',
        'NSPrivacyCollectedDataTypePhotosorVideos',
        'NSPrivacyCollectedDataTypeOtherUserContent',
      ];
      for (final dataType in expectedDataTypes) {
        expect(manifest, contains('<string>$dataType</string>'));
      }

      const expectedApiCategories = [
        'NSPrivacyAccessedAPICategoryFileTimestamp',
        'NSPrivacyAccessedAPICategoryDiskSpace',
        'NSPrivacyAccessedAPICategoryUserDefaults',
      ];
      for (final category in expectedApiCategories) {
        expect(manifest, contains('<string>$category</string>'));
      }
    });

    test('ios/Runner/Info.plist declares export compliance and pt-BR region',
        () {
      final infoPlist = File(
        p.join(repoRoot.path, 'ios', 'Runner', 'Info.plist'),
      ).readAsStringSync();

      expect(
        RegExp(
          r'<key>ITSAppUsesNonExemptEncryption</key>\s*<false/>',
        ).hasMatch(infoPlist),
        isTrue,
      );
      expect(
        RegExp(
          r'<key>CFBundleDevelopmentRegion</key>\s*<string>pt-BR</string>',
        ).hasMatch(infoPlist),
        isTrue,
      );
    });

    test('docs/PLAY_STORE_DATA_SAFETY.md and docs/RELEASE.md document store '
        'declarations consistently', () {
      final dataSafetyDoc = File(
        p.join(repoRoot.path, 'docs', 'PLAY_STORE_DATA_SAFETY.md'),
      ).readAsStringSync();
      final releaseDoc = File(
        p.join(repoRoot.path, 'docs', 'RELEASE.md'),
      ).readAsStringSync();

      const expectedDataSafetyTokens = [
        'southamerica-east1',
        'Controlador',
        'Operador',
        'Desconectar contador',
        'Excluir conta na nuvem',
        'Apagar todos os dados',
        'brasilapi.com.br',
        'NSPrivacyTracking = false',
        'NSPrivacyCollectedDataTypeEmailAddress',
        'NSPrivacyCollectedDataTypeUserID',
        'NSPrivacyCollectedDataTypeOtherFinancialInfo',
        'NSPrivacyCollectedDataTypePhotosorVideos',
        'NSPrivacyCollectedDataTypeOtherUserContent',
        'https://deduzai.app/privacy.html',
        'https://deduzai.app/support.html#exclusao-conta-nuvem',
        AppLegalConfig.supportEmail,
      ];
      for (final token in expectedDataSafetyTokens) {
        expect(dataSafetyDoc, contains(token));
      }

      expect(
        releaseDoc,
        contains('Play Store Data Safety & Hybrid Firebase Compliance'),
      );
      expect(releaseDoc, contains('docs/PLAY_STORE_DATA_SAFETY.md'));
      expect(
        releaseDoc,
        contains('https://deduzai.app/support.html#exclusao-conta-nuvem'),
      );
    });
  });

  group('B2B external billing & pricing audit', () {
    test('lib/ contains zero external payment URLs, pricing, or upgrade CTAs',
        () {
      final libDir = Directory(p.join(repoRoot.path, 'lib'));
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList();

      expect(dartFiles, isNotEmpty);

      const forbiddenTokens = [
        'stripe',
        'asaas',
        'mercadopago',
        'pagarme',
        'checkout',
        'assinatura',
        'fazer upgrade',
        'assinar plano',
        'plano mensal',
        'plano anual',
      ];

      final violations = <String>[];

      for (final file in dartFiles) {
        final relativePath = p.relative(file.path, from: repoRoot.path);
        final lowerContent = file.readAsStringSync().toLowerCase();

        for (final token in forbiddenTokens) {
          if (lowerContent.contains(token)) {
            violations.add('$relativePath contains "$token"');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Prohibited billing/pricing terms found in mobile source:\n'
            '${violations.join('\n')}',
      );

      for (final fileName in ['privacy.html', 'support.html']) {
        final htmlLower = File(
          p.join(repoRoot.path, 'docs', 'site', fileName),
        ).readAsStringSync().toLowerCase();
        for (final token in forbiddenTokens) {
          expect(
            htmlLower,
            isNot(contains(token)),
            reason: 'docs/site/$fileName must not contain "$token"',
          );
        }
      }
    });
  });
}
