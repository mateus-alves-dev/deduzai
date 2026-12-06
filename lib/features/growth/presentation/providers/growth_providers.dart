import 'package:deduzai/features/growth/data/growth_share_service.dart';
import 'package:deduzai/features/growth/data/share_card_renderer.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/domain/share_card_data_builder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final shareCardDataBuilderProvider = Provider<ShareCardDataBuilder>(
  (ref) => const ShareCardDataBuilder(),
);

final shareCardRendererProvider = Provider<ShareCardRenderer>(
  (ref) => const ShareCardRenderer(),
);

final growthShareServiceProvider = Provider<GrowthShareService>(
  (ref) => const GrowthShareService(),
);

final growthShareControllerProvider =
    NotifierProvider<GrowthShareController, bool>(
      GrowthShareController.new,
    );

/// Tracks active share execution (`true` while busy) to guard against
/// concurrent duplicate share triggers.
class GrowthShareController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Renders [boundaryKey] to PNG and opens the native share sheet.
  ///
  /// Returns `false` if another share action is already in progress.
  Future<bool> shareCard({
    required GlobalKey boundaryKey,
    required ShareCardData data,
    required Rect shareOrigin,
  }) async {
    if (state) return false;
    state = true;
    try {
      final renderer = ref.read(shareCardRendererProvider);
      final shareService = ref.read(growthShareServiceProvider);
      final file = await renderer.renderBoundaryToPng(
        boundaryKey: boundaryKey,
        fiscalYear: data.fiscalYear,
        format: data.format,
      );
      await shareService.shareCardImage(
        imageFile: file,
        data: data,
        shareOrigin: shareOrigin,
      );
      return true;
    } finally {
      if (ref.mounted) {
        state = false;
      }
    }
  }

  /// Opens the native share sheet with a direct invitation link.
  ///
  /// Returns `false` if another share action is already in progress.
  Future<bool> shareInvite({required Rect shareOrigin}) async {
    if (state) return false;
    state = true;
    try {
      await ref
          .read(growthShareServiceProvider)
          .shareInvite(shareOrigin: shareOrigin);
      return true;
    } finally {
      if (ref.mounted) {
        state = false;
      }
    }
  }
}
