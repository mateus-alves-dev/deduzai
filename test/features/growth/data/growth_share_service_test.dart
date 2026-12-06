import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/features/growth/data/growth_share_service.dart';
import 'package:deduzai/features/growth/data/share_card_renderer.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/presentation/providers/growth_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:share_plus/share_plus.dart';

class _MockShareCardRenderer extends Mock implements ShareCardRenderer {}

void main() {
  setUpAll(() {
    registerFallbackValue(GlobalKey());
    registerFallbackValue(ShareCardFormat.square);
  });

  group('GrowthShareService', () {
    test(
      'shareCardImage passes PNG file, caption with UTM, and origin',
      () async {
      ShareParams? captured;
      final service = GrowthShareService(
        shareInvoker: (params) async {
          captured = params;
        },
      );

      final file = File('/tmp/deduzai_share_ir_2026_square.png');
      const data = ShareCardData(
        fiscalYear: 2026,
        readinessScore: 95,
        organizedReceiptsCount: 10,
        activeCategoriesCount: 3,
      );
      const origin = Rect.fromLTWH(10, 20, 100, 40);

      await service.shareCardImage(
        imageFile: file,
        data: data,
        shareOrigin: origin,
      );

      expect(captured, isNotNull);
      expect(captured!.files, isNotNull);
      expect(captured!.files!.length, 1);
      expect(captured!.files!.first.path, file.path);
      expect(captured!.files!.first.mimeType, 'image/png');
      expect(captured!.text, contains('IR 2026'));
      expect(captured!.text, contains('95%'));
      expect(captured!.text, contains('utm_source=app_share'));
      expect(captured!.text, contains('utm_medium=card'));
      expect(captured!.text, contains('utm_campaign=ir_2026'));
      expect(captured!.subject, 'Meu resumo IR 2026 no DeduzAí');
      expect(captured!.sharePositionOrigin, origin);
    });

    test(
      'shareInvite passes Portuguese invite, UTM link, and origin',
      () async {
      ShareParams? captured;
      final service = GrowthShareService(
        shareInvoker: (params) async {
          captured = params;
        },
      );
      const origin = Rect.fromLTWH(5, 15, 200, 50);

      await service.shareInvite(shareOrigin: origin);

      expect(captured, isNotNull);
      expect(captured!.files, isNull);
      expect(captured!.text, contains('DeduzAí'));
      expect(captured!.text, contains('utm_source=app_share'));
      expect(captured!.text, contains('utm_medium=invite'));
      expect(captured!.text, contains('utm_campaign=invite_settings'));
      expect(captured!.subject, AppGrowthConfig.inviteShareSubject);
      expect(captured!.sharePositionOrigin, origin);
    });
  });

  group('GrowthShareController', () {
    test(
      'prevents concurrent triggers and resets busy state on success',
      () async {
      final mockRenderer = _MockShareCardRenderer();
      when(
        () => mockRenderer.renderBoundaryToPng(
          boundaryKey: any(named: 'boundaryKey'),
          fiscalYear: any(named: 'fiscalYear'),
          format: any(named: 'format'),
        ),
      ).thenAnswer((_) async => File('/tmp/card.png'));

      final shareCompleter = Completer<void>();
      var shareCalls = 0;
      final service = GrowthShareService(
        shareInvoker: (_) {
          shareCalls++;
          return shareCompleter.future;
        },
      );

      final container = ProviderContainer(
        overrides: [
          shareCardRendererProvider.overrideWithValue(mockRenderer),
          growthShareServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      const data = ShareCardData(
        fiscalYear: 2026,
        readinessScore: 100,
        organizedReceiptsCount: 4,
        activeCategoriesCount: 2,
      );
      final key = GlobalKey();
      const origin = Rect.fromLTWH(0, 0, 10, 10);

      final firstFuture = container
          .read(growthShareControllerProvider.notifier)
          .shareCard(boundaryKey: key, data: data, shareOrigin: origin);

      expect(container.read(growthShareControllerProvider), isTrue);

      final secondResult = await container
          .read(growthShareControllerProvider.notifier)
          .shareCard(boundaryKey: key, data: data, shareOrigin: origin);
      expect(secondResult, isFalse);

      shareCompleter.complete();
      final firstResult = await firstFuture;

      expect(firstResult, isTrue);
      expect(shareCalls, 1);
      expect(container.read(growthShareControllerProvider), isFalse);
    });

    test('resets busy state when sharing throws an error', () async {
      final service = GrowthShareService(
        shareInvoker: (_) async => throw Exception('Share sheet failed'),
      );

      final container = ProviderContainer(
        overrides: [
          growthShareServiceProvider.overrideWithValue(service),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        () => container
            .read(growthShareControllerProvider.notifier)
            .shareInvite(shareOrigin: const Rect.fromLTWH(0, 0, 1, 1)),
        throwsException,
      );

      expect(container.read(growthShareControllerProvider), isFalse);
    });
  });
}
