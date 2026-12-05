import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/expense_entry/data/ocr_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pdf_receipt_service.g.dart';

enum PdfImportError { tooLarge, passwordProtected, corrupt, unsupportedFormat }

class PdfImportException implements Exception {
  const PdfImportException(this.error);

  final PdfImportError error;

  String get message => switch (error) {
    PdfImportError.tooLarge => 'Arquivo muito grande (máximo 20 MB).',
    PdfImportError.passwordProtected =>
      'PDF protegido por senha não pode ser importado.',
    PdfImportError.corrupt || PdfImportError.unsupportedFormat =>
      'Não foi possível abrir este arquivo PDF.',
  };
}

@riverpod
PdfReceiptService pdfReceiptService(Ref ref) =>
    PdfReceiptService(ref.watch(ocrServiceProvider));

class PdfReceiptService {
  PdfReceiptService(
    this._ocr, {
    ReceiptStorageHelper storage = const ReceiptStorageHelper(),
    Future<Directory> Function()? temporaryDirectory,
    Duration extractionTimeout = const Duration(seconds: 15),
  }) : _storage = storage,
       _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _extractionTimeout = extractionTimeout;

  static const int maxBytes = 20 * 1024 * 1024;
  static const mimeType = 'application/pdf';

  final OcrService _ocr;
  final ReceiptStorageHelper _storage;
  final Future<Directory> Function() _temporaryDirectory;
  final Duration _extractionTimeout;

  Future<OcrResult> importFile(
    String sourcePath, {
    String? originalFileName,
    Future<bool> Function()? onTimeout,
  }) async {
    final source = File(sourcePath);
    File? saved;
    var keepCopy = false;
    try {
      await _validateFile(source);
      saved = await _storage.newReceiptFile('pdf');
      await source.copy(saved.path);
      await pdfrxFlutterInitialize();
      final document = await PdfDocument.openFile(
        saved.path,
        useProgressiveLoading: true,
      );

      final manual = OcrResult(
        status: OcrStatus.failure,
        imagePath: saved.path,
        mimeType: mimeType,
        originalFileName: originalFileName ?? p.basename(sourcePath),
        fromImport: true,
      );
      var stopped = false;
      try {
        final result = await waitForReceiptExtraction(
          _extract(document, manual, () => stopped),
          manualResult: manual,
          onTimeout: onTimeout,
          timeout: _extractionTimeout,
        );
        keepCopy = true;
        return result;
      } finally {
        stopped = true;
      }
    } on PdfPasswordException {
      throw const PdfImportException(PdfImportError.passwordProtected);
    } on PdfException {
      throw const PdfImportException(PdfImportError.corrupt);
    } on FileSystemException {
      throw const PdfImportException(PdfImportError.corrupt);
    } finally {
      if (!keepCopy && saved != null) {
        await ReceiptStorageHelper.deleteCopy(saved.path);
      }
    }
  }

  Future<void> _validateFile(File file) async {
    if (await file.length() > maxBytes) {
      throw const PdfImportException(PdfImportError.tooLarge);
    }
    final reader = await file.open();
    try {
      final header = await reader.read(5);
      if (String.fromCharCodes(header) != '%PDF-') {
        throw const PdfImportException(PdfImportError.unsupportedFormat);
      }
    } finally {
      await reader.close();
    }
  }

  Future<OcrResult> _extract(
    PdfDocument document,
    OcrResult manual,
    bool Function() stopped,
  ) async {
    try {
      await document.loadPagesProgressively<void>(
        onPageLoadProgress: (loaded, _, _) => loaded < 2 && !stopped(),
      );
      if (stopped()) return manual;
      final pages = document.pages.take(2).toList();
      if (pages.isEmpty) throw const PdfImportException(PdfImportError.corrupt);

      final embeddedText = StringBuffer();
      for (final page in pages) {
        if (stopped()) return manual;
        try {
          embeddedText.writeln((await page.loadText())?.fullText ?? '');
        } on Exception {
          // Try OCR when the page's embedded text cannot be read.
        }
      }
      final text = embeddedText.toString();
      final embedded = _parse(text, manual);
      final textLength = text.replaceAll(RegExp(r'\s'), '').length;
      final needsOcr =
          textLength < 30 ||
          (embedded.status == OcrStatus.failure && textLength < 80);
      if (!needsOcr) return embedded;

      final scanned = StringBuffer();
      for (final page in pages) {
        if (stopped()) return manual;
        try {
          scanned.writeln(await _recognizePage(page, stopped));
        } on Exception {
          // Keep any text obtained from earlier pages.
        }
      }
      return _parse('$scanned\n$text', manual);
    } finally {
      await document.dispose();
    }
  }

  OcrResult _parse(String text, OcrResult manual) => _ocr.parseText(
    text,
    manual.imagePath,
    mimeType: mimeType,
    originalFileName: manual.originalFileName,
    fromImport: true,
  );

  Future<String> _recognizePage(PdfPage page, bool Function() stopped) async {
    final scale = math.min(200 / 72, 1600 / page.width);
    final boundedScale = math.min(scale, 2400 / page.height);
    final rendered = await page.render(
      fullWidth: math.max(1, page.width * boundedScale),
      fullHeight: math.max(1, page.height * boundedScale),
    );
    if (rendered == null) return '';
    try {
      if (stopped()) return '';
      final image = await rendered.createImage();
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null || stopped()) return '';
        final temp = await _temporaryDirectory();
        final directory = await temp.createTemp('receipt_pdf_');
        final file = File(p.join(directory.path, 'page.png'));
        try {
          await file.writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
          return stopped() ? '' : await _ocr.recognizeTextFromFile(file.path);
        } finally {
          await directory.delete(recursive: true);
        }
      } finally {
        image.dispose();
      }
    } finally {
      rendered.dispose();
    }
  }
}
