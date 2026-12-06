import 'dart:io';
import 'dart:ui';

import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:share_plus/share_plus.dart';

/// Invokes the platform share sheet with the provided [ShareParams].
typedef ShareParamsInvoker = Future<void> Function(ShareParams params);

Future<void> _defaultShareInvoker(ShareParams params) async {
  await SharePlus.instance.share(params);
}

/// Coordinates native sharing for generated IR cards and direct app invites.
class GrowthShareService {
  const GrowthShareService({
    ShareParamsInvoker? shareInvoker,
  }) : _shareInvoker = shareInvoker ?? _defaultShareInvoker;

  final ShareParamsInvoker _shareInvoker;

  /// Shares a rendered PNG summary card alongside a privacy-safe caption.
  Future<void> shareCardImage({
    required File imageFile,
    required ShareCardData data,
    required Rect shareOrigin,
  }) async {
    final caption = AppGrowthConfig.buildCardShareCaption(
      fiscalYear: data.fiscalYear,
      readinessScore: data.readinessScore,
    );

    await _shareInvoker(
      ShareParams(
        files: [XFile(imageFile.path, mimeType: 'image/png')],
        text: caption,
        subject: 'Meu resumo IR ${data.fiscalYear} no DeduzAí',
        sharePositionOrigin: shareOrigin,
      ),
    );
  }

  /// Shares a direct Portuguese invitation message with invite UTM URL.
  Future<void> shareInvite({
    required Rect shareOrigin,
  }) async {
    final message = AppGrowthConfig.buildDirectInviteMessage();

    await _shareInvoker(
      ShareParams(
        text: message,
        subject: AppGrowthConfig.inviteShareSubject,
        sharePositionOrigin: shareOrigin,
      ),
    );
  }
}
