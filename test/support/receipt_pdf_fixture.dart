import 'dart:convert';
import 'dart:io';

import 'package:pdf/widgets.dart' as pdf;
import 'package:pdfrx/pdfrx.dart';

const receiptIssuer = 'Clinica Exemplo';
const receiptCnpj = '11.222.333/0001-81';
const receiptDate = '15/03/2025';
const receiptAmount = r'TOTAL R$ 180,00';

/// Flutter stages native test assets under build/native_assets. PDFium 0.2
/// needs the path explicitly when launched through flutter_tester.
void configurePdfiumForTests() {
  final library = switch (Platform.operatingSystem) {
    'macos' => 'libpdfium.dylib',
    'windows' => 'pdfium.dll',
    _ => 'libpdfium.so',
  };
  Pdfrx.pdfiumModulePath = File(
    'build/native_assets/${Platform.operatingSystem}/$library',
  ).absolute.path;
  Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
}

Future<File> writeDigitalReceipt(Directory directory) async {
  final document = pdf.Document()
    ..addPage(
      pdf.Page(
        build: (_) => pdf.Column(
          children: [
            pdf.Text('Razao Social: $receiptIssuer'),
            pdf.Text('CNPJ: $receiptCnpj'),
          ],
        ),
      ),
    )
    ..addPage(
      pdf.Page(
        build: (_) => pdf.Column(
          children: [
            pdf.Text('Data: $receiptDate'),
            pdf.Text(receiptAmount),
          ],
        ),
      ),
    );
  return File('${directory.path}/digital.pdf').writeAsBytes(
    await document.save(),
  );
}

Future<File> writeScannedReceipt(Directory directory) async {
  final image = pdf.MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAFUl'
      'EQVR4nGN88eIFAzbAhFV00EoAACF2AshCZ2ThAAAAAElFTkSuQmCC',
    ),
  );
  final document = pdf.Document();
  for (var page = 0; page < 3; page++) {
    document.addPage(pdf.Page(build: (_) => pdf.Image(image)));
  }
  return File('${directory.path}/scanned.pdf').writeAsBytes(
    await document.save(),
  );
}
