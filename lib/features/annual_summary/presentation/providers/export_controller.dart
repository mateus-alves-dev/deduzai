import 'dart:io';

import 'package:deduzai/features/annual_summary/presentation/widgets/export_format_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

enum ExportScope { annual, monthly, search }

typedef ShareableExport = ({File file, String? warning});

final exportControllerProvider =
    NotifierProvider<ExportController, ExportScope?>(
      ExportController.new,
    );

class ExportController extends Notifier<ExportScope?> {
  @override
  ExportScope? build() => null;

  Future<void> run({
    required BuildContext context,
    required ExportScope scope,
    required ExportFormat format,
    required Rect shareOrigin,
    required Future<ShareableExport> Function() generate,
  }) async {
    if (state != null) return;
    state = scope;
    try {
      final export = await generate();
      if (!context.mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(export.file.path, mimeType: format.mimeType)],
          sharePositionOrigin: shareOrigin,
        ),
      );
      final warning = export.warning;
      if (context.mounted && warning != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warning)),
        );
      }
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao exportar. Tente novamente.')),
        );
      }
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

/// The share popover needs an on-screen anchor on iPad.
Rect exportShareOrigin(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : const Rect.fromLTWH(0, 0, 1, 1);
}
