import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/expense_entry/data/ocr_service.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/receipt_pdf_fixture.dart';

class _RecordingOcr extends OcrService {
  _RecordingOcr(this.recognize);

  final Future<String> Function(int page) recognize;
  final paths = <String>[];

  @override
  Future<String> recognizeTextFromFile(String imagePath) async {
    expect(File(imagePath).existsSync(), isTrue);
    expect(imagePath, endsWith('.png'));
    expect(paths.every((path) => !File(path).existsSync()), isTrue);
    paths.add(imagePath);
    return recognize(paths.length);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  configurePdfiumForTests();
  late Directory root;
  late Directory documents;
  late Directory temporary;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pdf_receipt_test_');
    addTearDown(() => root.delete(recursive: true));
    documents = await Directory('${root.path}/documents').create();
    temporary = await Directory('${root.path}/temp').create();
  });

  PdfReceiptService service(
    OcrService ocr, {
    Duration timeout = const Duration(seconds: 15),
  }) => PdfReceiptService(
    ocr,
    storage: ReceiptStorageHelper(
      documentsDirectoryProvider: () async => documents,
    ),
    temporaryDirectory: () async => temporary,
    extractionTimeout: timeout,
  );

  Matcher rejects(PdfImportError error) => throwsA(
    isA<PdfImportException>().having((e) => e.error, 'error', error),
  );

  test('rejects a file larger than 20 MiB without copying', () async {
    final oversized = File('${root.path}/large.pdf');
    final handle = await oversized.open(mode: FileMode.write);
    await handle.writeString('%PDF-');
    await handle.truncate(PdfReceiptService.maxBytes + 1);
    await handle.close();

    await expectLater(
      service(const OcrService()).importFile(oversized.path),
      rejects(PdfImportError.tooLarge),
    );
    expect(documents.listSync(), isEmpty);
  });

  test('rejects non-PDF, malformed and missing files', () async {
    final nonPdf = await File(
      '${root.path}/other.pdf',
    ).writeAsString('not a PDF');
    final malformed = await File(
      '${root.path}/bad.pdf',
    ).writeAsString('%PDF-1.7');
    final pdfs = service(const OcrService());

    await expectLater(
      pdfs.importFile(nonPdf.path),
      rejects(PdfImportError.unsupportedFormat),
    );
    await expectLater(
      pdfs.importFile(malformed.path),
      rejects(PdfImportError.corrupt),
    );
    await expectLater(
      pdfs.importFile('${root.path}/missing.pdf'),
      rejects(PdfImportError.corrupt),
    );
    expect(documents.listSync(), isEmpty);
  });

  test('rejects password-protected PDFs without keeping a copy', () async {
    final encoded = await File(
      'test/fixtures/password_protected_receipt.pdf.base64',
    ).readAsString();
    final source = await File('${root.path}/protected.pdf').writeAsBytes(
      base64Decode(encoded.trim()),
    );
    await expectLater(
      service(const OcrService()).importFile(source.path),
      rejects(PdfImportError.passwordProtected),
    );
    expect(documents.listSync(), isEmpty);
  });

  test(
    'extracts two pages of embedded text and stores unchanged bytes',
    () async {
      final source = await writeDigitalReceipt(root);
      final ocr = _RecordingOcr(
        (_) async => throw StateError('Unexpected OCR'),
      );
      final result = await service(ocr).importFile(source.path);
      expect(result.status, OcrStatus.success);
      expect(result.valor, 18000);
      expect(result.cnpj, '11222333000181');
      expect(result.data, DateTime(2025, 3, 15));
      expect(result.beneficiario, receiptIssuer);
      expect(result.isPdf, isTrue);
      expect(result.fromImport, isTrue);
      expect(result.originalFileName, 'digital.pdf');
      expect(ocr.paths, isEmpty);
      expect(result.imagePath, startsWith(documents.path));
      expect(
        await File(result.imagePath).readAsBytes(),
        await source.readAsBytes(),
      );
    },
  );

  test(
    'scanned PDF recognizes the first two pages and cleans each PNG',
    () async {
      final source = await writeScannedReceipt(root);
      final ocr = _RecordingOcr(
        (page) async => page == 1
            ? 'Razao Social: $receiptIssuer\nCNPJ: $receiptCnpj'
            : 'Data: $receiptDate\n$receiptAmount',
      );
      final result = await service(ocr).importFile(source.path);
      expect(result.status, OcrStatus.success);
      expect(result.valor, 18000);
      expect(result.mimeType, 'application/pdf');
      expect(ocr.paths, hasLength(2));
      expect(temporary.listSync(), isEmpty);
    },
  );

  test(
    'partial or failed OCR retains the PDF and cleans temporary files',
    () async {
      final source = await writeScannedReceipt(root);
      final partial = await service(
        _RecordingOcr((page) async {
          if (page == 1) return receiptAmount;
          throw const FormatException('Unreadable page');
        }),
      ).importFile(source.path);
      final failure = await service(
        _RecordingOcr((_) async => throw const FormatException()),
      ).importFile(source.path);

      expect(partial.status, OcrStatus.partial);
      expect(partial.valor, 18000);
      expect(failure.status, OcrStatus.failure);
      for (final receipt in [partial, failure]) {
        expect(receipt.mimeType, 'application/pdf');
        expect(
          await File(receipt.imagePath).readAsBytes(),
          await source.readAsBytes(),
        );
      }
      expect(temporary.listSync(), isEmpty);
    },
  );

  test('waiting after timeout uses the in-flight extraction', () async {
    final recognition = Completer<OcrResult>();
    const manual = OcrResult(status: OcrStatus.failure, imagePath: 'saved.pdf');
    final extracted = manual.copyWith(status: OcrStatus.partial, valor: 18000);
    var timeouts = 0;
    final result = await waitForReceiptExtraction(
      recognition.future,
      manualResult: manual,
      timeout: Duration.zero,
      onTimeout: () async {
        timeouts++;
        recognition.complete(extracted);
        return true;
      },
    );
    expect(timeouts, 1);
    expect(result, extracted);
  });
}
