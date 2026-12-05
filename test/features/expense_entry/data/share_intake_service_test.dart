import 'dart:io';

import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/expense_entry/data/ocr_service.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:deduzai/features/expense_entry/data/share_intake_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/receipt_pdf_fixture.dart';

class _ImageOcr extends OcrService {
  _ImageOcr({required super.storage});

  @override
  Future<String> recognizeTextFromFile(String imagePath) async => receiptAmount;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  configurePdfiumForTests();

  late Directory staging;
  late Directory documents;
  late ShareIntakeService service;

  setUp(() async {
    final root = await Directory.systemTemp.createTemp('share_intake_test_');
    addTearDown(() => root.delete(recursive: true));
    staging = await Directory('${root.path}/shared_intake').create();
    documents = await Directory('${root.path}/documents').create();
    final storage = ReceiptStorageHelper(
      documentsDirectoryProvider: () async => documents,
    );
    final ocr = _ImageOcr(storage: storage);
    service = ShareIntakeService(PdfReceiptService(ocr, storage: storage), ocr);
  });

  test(
    'imports a PDF with its original file name and cleans staging',
    () async {
      final file = await writeDigitalReceipt(staging);
      final result = await service.process(
        SharedFilePayload(
          path: file.path,
          mimeType: 'application/pdf',
          fileName: 'NFS-e.pdf',
        ),
      );

      expect(result.receipt.valor, 18000);
      expect(result.receipt.fromImport, isTrue);
      expect(result.receipt.isPdf, isTrue);
      expect(result.receipt.originalFileName, 'NFS-e.pdf');
      expect(result.hadExtraFiles, isFalse);
      expect(File(result.receipt.imagePath).existsSync(), isTrue);
      expect(staging.listSync(), isEmpty);
    },
  );

  test('imports a shared PNG and flags extra files', () async {
    const png = [137, 80, 78, 71, 13, 10, 26, 10, 0];
    final file = await File('${staging.path}/selected').writeAsBytes(png);
    final result = await service.process(
      SharedFilePayload(
        path: file.path,
        mimeType: 'image/png',
        extraFileCount: 2,
      ),
    );

    expect(result.receipt.valor, 18000);
    expect(result.receipt.fromImport, isTrue);
    expect(result.receipt.mimeType, 'image/png');
    expect(result.hadExtraFiles, isTrue);
    expect(await File(result.receipt.imagePath).readAsBytes(), png);
    expect(staging.listSync(), isEmpty);
  });

  test('rejects unsupported MIME and removes its staging file', () async {
    final file = await File('${staging.path}/other.txt').writeAsString('text');
    await expectLater(
      service.process(
        SharedFilePayload(path: file.path, mimeType: 'text/plain'),
      ),
      throwsA(ShareIntakeException.unsupported),
    );
    expect(staging.listSync(), isEmpty);
    expect(documents.listSync(), isEmpty);
  });

  test('removes staging when the PDF is invalid', () async {
    final file = await File(
      '${staging.path}/bad.pdf',
    ).writeAsString('%PDF-1.7');
    await expectLater(
      service.process(
        SharedFilePayload(path: file.path, mimeType: 'application/pdf'),
      ),
      throwsA(isA<PdfImportException>()),
    );
    expect(staging.listSync(), isEmpty);
    expect(documents.listSync(), isEmpty);
  });
}
