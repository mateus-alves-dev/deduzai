import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves the directory where temporary share card PNG files are written.
typedef TempDirectoryProvider = Future<Directory> Function();

/// Thrown when a share card boundary cannot be captured or encoded to PNG.
class ShareCardRenderException implements Exception {
  const ShareCardRenderException(this.message);

  final String message;

  @override
  String toString() => 'ShareCardRenderException: $message';
}

/// Captures a [RenderRepaintBoundary] locally into a temporary PNG file.
class ShareCardRenderer {
  const ShareCardRenderer({
    TempDirectoryProvider? tempDirectoryProvider,
    this.pixelRatio = 3.0,
  }) : _tempDirectoryProvider = tempDirectoryProvider;

  final TempDirectoryProvider? _tempDirectoryProvider;
  final double pixelRatio;

  /// Captures [boundaryKey] into a deterministic PNG file in temp storage.
  Future<File> renderBoundaryToPng({
    required GlobalKey boundaryKey,
    required int fiscalYear,
    required ShareCardFormat format,
  }) async {
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase != SchedulerPhase.idle) {
      await binding.endOfFrame;
    }

    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw const ShareCardRenderException(
        'Cartão indisponível para renderização.',
      );
    }

    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    final ByteData? byteData;
    try {
      byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    } finally {
      image.dispose();
    }

    if (byteData == null) {
      throw const ShareCardRenderException('Falha ao codificar imagem PNG.');
    }

    final tempDir = await (_tempDirectoryProvider ?? getTemporaryDirectory)();
    final fileName = 'deduzai_share_ir_${fiscalYear}_${format.fileSuffix}.png';
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file;
  }
}
