import 'package:deduzai/core/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

bool isPdfReceipt(Receipt receipt) =>
    receipt.mimeType == 'application/pdf' ||
    receipt.localPath.toLowerCase().endsWith('.pdf');

Future<void> shareReceiptFile(BuildContext context, Receipt receipt) async {
  final anchor = context.findRenderObject();
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            receipt.localPath,
            mimeType: isPdfReceipt(receipt)
                ? 'application/pdf'
                : receipt.mimeType,
          ),
        ],
        subject: 'Comprovante de gasto — DeduzAí',
        sharePositionOrigin: anchor is RenderBox
            ? anchor.localToGlobal(Offset.zero) & anchor.size
            : null,
      ),
    );
  } on Exception {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Arquivo não encontrado.')),
      );
    }
  }
}
