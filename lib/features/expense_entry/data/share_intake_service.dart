import 'dart:io';

import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/expense_entry/data/ocr_service.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SharedFilePayload {
  const SharedFilePayload({
    this.path,
    this.mimeType,
    this.fileName,
    this.extraFileCount = 0,
    this.error,
  });

  factory SharedFilePayload.fromMap(Map<Object?, Object?> map) =>
      SharedFilePayload(
        path: map['path'] as String?,
        mimeType: map['mimeType'] as String?,
        fileName: map['fileName'] as String?,
        extraFileCount: map['extraFileCount'] as int? ?? 0,
        error: switch (map['error']) {
          'unsupported' => ShareIntakeException.unsupported,
          'tooLarge' => ShareIntakeException.tooLarge,
          null => null,
          _ => ShareIntakeException.unreadable,
        },
      );

  final String? path;
  final String? mimeType;
  final String? fileName;
  final int extraFileCount;
  final ShareIntakeException? error;

  Future<void> deleteStagingFile() async {
    final stagedPath = path;
    if (stagedPath != null) await ReceiptStorageHelper.deleteCopy(stagedPath);
  }
}

class ShareIntakeChannel {
  const ShareIntakeChannel();

  static const _channel = 'br.com.skillo.deduzai/share_intake';
  static const _methods = MethodChannel(_channel);
  static const _events = EventChannel('$_channel/events');

  Future<SharedFilePayload?> getInitialSharedFile() async {
    final payload = await _methods.invokeMapMethod<Object?, Object?>(
      'getInitialSharedFile',
    );
    return payload == null ? null : SharedFilePayload.fromMap(payload);
  }

  Stream<SharedFilePayload> get events => _events.receiveBroadcastStream().map(
    (payload) => SharedFilePayload.fromMap(payload as Map<Object?, Object?>),
  );
}

enum ShareIntakeException implements Exception {
  unsupported('Formato não suportado. Compartilhe uma imagem ou PDF.'),
  unreadable('Não foi possível abrir o comprovante compartilhado.'),
  tooLarge('Arquivo muito grande (máximo 20 MB).')
  ;

  const ShareIntakeException(this.message);

  final String message;
}

typedef SharedReceipt = ({OcrResult receipt, bool hadExtraFiles});

final shareIntakeChannelProvider = Provider<ShareIntakeChannel>(
  (ref) => const ShareIntakeChannel(),
);

final shareIntakeServiceProvider = Provider<ShareIntakeService>(
  (ref) => ShareIntakeService(
    ref.watch(pdfReceiptServiceProvider),
    ref.watch(ocrServiceProvider),
  ),
);

class ShareIntakeService {
  const ShareIntakeService(this._pdf, this._ocr);

  final PdfReceiptService _pdf;
  final OcrService _ocr;

  Future<SharedReceipt> process(
    SharedFilePayload payload, {
    Future<bool> Function()? onTimeout,
  }) async {
    try {
      final intakeError = payload.error;
      if (intakeError != null) throw intakeError;
      final mimeType = payload.mimeType?.trim().toLowerCase() ?? '';
      final isPdf = mimeType == PdfReceiptService.mimeType;
      if (!isPdf && !mimeType.startsWith('image/')) {
        throw ShareIntakeException.unsupported;
      }
      final path = payload.path;
      if (path == null) {
        throw ShareIntakeException.unreadable;
      }

      final receipt = isPdf
          ? await _pdf.importFile(
              path,
              originalFileName: payload.fileName,
              onTimeout: onTimeout,
            )
          : await _importImage(path, payload.fileName, onTimeout);
      return (receipt: receipt, hadExtraFiles: payload.extraFileCount > 0);
    } finally {
      await payload.deleteStagingFile();
    }
  }

  Future<OcrResult> _importImage(
    String path,
    String? fileName,
    Future<bool> Function()? onTimeout,
  ) async {
    String? savedPath;
    try {
      final saved = await _ocr.saveImage(File(path));
      savedPath = saved.path;
      return await _ocr.processImage(
        saved.path,
        mimeType: saved.mimeType,
        originalFileName: fileName,
        fromImport: true,
        onTimeout: onTimeout,
      );
    } on Exception {
      if (savedPath != null) await ReceiptStorageHelper.deleteCopy(savedPath);
      throw ShareIntakeException.unreadable;
    }
  }
}
