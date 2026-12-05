import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/features/annual_summary/data/dossier_export_service.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;

import 'pdf_test_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const summaryService = AnnualSummaryService();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final date = DateTime(2025, 3, 14);
  late Directory directory;
  late AppDatabase db;
  late DossierExportService service;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('deduzai_dossier_test_');
    messenger.setMockMethodCallHandler(
      channel,
      (call) async =>
          call.method == 'getTemporaryDirectory' ? directory.path : null,
    );
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = DossierExportService(ExportService(receiptDao: db.receiptDao));
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await db.close();
    directory.deleteSync(recursive: true);
  });

  Expense expense(
    String id, {
    String category = 'saude',
    String? beneficiary,
    String? receiptPath,
  }) => Expense(
    id: id,
    date: date,
    category: category,
    amountInCents: 10000,
    description: 'Despesa $id',
    beneficiario: beneficiary,
    receiptPath: receiptPath,
    origem: 'MANUAL',
    createdAt: date,
  );

  Future<Map<String, List<int>>> unzip(File zip) async => {
    for (final entry in ZipDecoder().decodeBytes(await zip.readAsBytes()))
      entry.name: entry.content,
  };

  Map<String, Object?> manifest(Map<String, List<int>> entries) =>
      (jsonDecode(utf8.decode(entries['manifest.json']!)) as Map)
          .cast<String, Object?>();

  test(
    'packages original ZIP receipts and maps missing and archived paths',
    () async {
      final photo = img.encodeJpg(img.Image(width: 30, height: 60));
      final jpeg = File('${directory.path}/first.JPG')..writeAsBytesSync(photo);
      final jpegCollision = File('${directory.path}/second.jpg')
        ..writeAsBytesSync(photo);
      final fonts = await PdfFontBundle.load();
      final sourcePdf = pw.Document(
        theme: pw.ThemeData.withFont(base: pw.Font.ttf(fonts.regular)),
      )..addPage(pw.Page(build: (_) => pw.Text('Synthetic PDF receipt')));
      final pdfBytes = await sourcePdf.save();
      final original = File('${directory.path}/pdf-receipt')
        ..writeAsBytesSync(pdfBytes);
      final missing = '${directory.path}/missing.jpg';
      final expenses = [
        expense(
          'two',
          beneficiary: 'Clinica Sao Jose',
          receiptPath: jpegCollision.path,
        ),
        expense('one', beneficiary: 'Clínica São José', receiptPath: jpeg.path),
        expense('unavailable', category: 'educacao'),
      ];
      for (final entry in expenses) {
        await db.into(db.expenses).insert(entry);
      }
      for (final (id, expenseId, path, mime, day) in [
        ('r2', 'one', original.path, 'application/pdf', 2),
        ('r1', 'one', jpeg.path, 'image/jpeg', 1),
        ('r3', 'unavailable', missing, 'image/jpeg', 3),
      ]) {
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: id,
            expenseId: expenseId,
            localPath: path,
            mimeType: Value(mime),
            createdAt: DateTime(2025, 4, day),
          ),
        );
      }
      final summary = summaryService.computeSync(
        expenses,
        2025,
        dependentCount: 1,
      );
      final result = await service.generateDossier(summary, expenses);
      final withAppendix = await service.generateDossier(
        summary,
        expenses,
        options: const ExportOptions(includeReceiptAppendix: true),
      );

      expect(
        result.zipFile.uri.pathSegments.last,
        matches(RegExp(r'^DeduzAi_Dossie_IR_2025_\d{8}_\d{6}\.zip$')),
      );
      expect(result.zipFile.path, isNot(withAppendix.zipFile.path));
      expect(result.receiptCount, 3);
      expect(result.missingReceipts.single.expenseId, 'unavailable');
      expect(result.missingReceipts.single.localPath, missing);

      final entries = await unzip(result.zipFile);
      final appended = await unzip(withAppendix.zipFile);
      const firstPath = 'comprovantes/saude/2025-03-14_clinica_sao_jose.jpg';
      const pdfPath = 'comprovantes/saude/2025-03-14_clinica_sao_jose_2.pdf';
      const thirdPath = 'comprovantes/saude/2025-03-14_clinica_sao_jose_3.jpg';
      expect(
        entries.keys,
        unorderedEquals([
          'despesas_IR_2025.csv',
          'relatorio_IR_2025.pdf',
          'manifest.json',
          firstPath,
          pdfPath,
          thirdPath,
        ]),
      );
      expect(entries[firstPath], photo);
      expect(entries[pdfPath], pdfBytes);
      expect(appended[pdfPath], pdfBytes);
      expect(entries[thirdPath], photo);
      expect(entries['despesas_IR_2025.csv']!.take(3), [0xEF, 0xBB, 0xBF]);
      final report = entries['relatorio_IR_2025.pdf']!;
      expect(ascii.decode(report.sublist(0, 5)), '%PDF-');
      expect(readPdfText(report).join(' '), isNot(contains('Anexo')));
      final appendix = readPdfText(
        appended['relatorio_IR_2025.pdf']!,
      ).join(' ');
      expect('Anexo de Comprovantes'.allMatches(appendix), hasLength(3));
      expect(
        'Comprovante indisponível no dispositivo'.allMatches(appendix),
        hasLength(1),
      );

      final json = manifest(entries);
      expect(json['fiscalYear'], 2025);
      expect(DateTime.parse(json['generatedAt']! as String).isUtc, isTrue);
      expect(json['expenseCount'], 3);
      expect(json['receiptCount'], 3);
      expect(json['totalInCents'], 30000);
      expect(json['totalDeductibleInCents'], summary.totalDeductibleInCents);
      expect(json['dependentCount'], 1);
      expect(
        json['dependentDeductionInCents'],
        summary.dependentDeductionInCents,
      );
      final mapped = json['expenses']! as List<dynamic>;
      expect(mapped, [
        {
          'expenseId': 'one',
          'date': '2025-03-14',
          'category': 'saude',
          'description': 'Despesa one',
          'amountInCents': 10000,
          'receiptPaths': [firstPath, pdfPath],
        },
        containsPair('receiptPaths', [thirdPath]),
        containsPair('receiptPaths', isEmpty),
      ]);
      expect(json['missingReceipts'], [
        {'expenseId': 'unavailable', 'localPath': missing},
      ]);
    },
  );

  test('creates valid archives for years without receipts', () async {
    for (final expenses in [
      [expense('no-receipt')],
      <Expense>[],
    ]) {
      final summary = summaryService.computeSync(
        expenses,
        2025,
        dependentCount: expenses.isEmpty ? 1 : 0,
      );
      final result = await service.generateDossier(summary, expenses);
      final entries = await unzip(result.zipFile);
      expect(
        entries.keys,
        unorderedEquals([
          'despesas_IR_2025.csv',
          'relatorio_IR_2025.pdf',
          'manifest.json',
        ]),
      );
      final json = manifest(entries);
      expect(result.receiptCount, 0);
      expect(result.missingReceipts, isEmpty);
      expect(json['expenseCount'], expenses.length);
      expect(json['receiptCount'], 0);
      expect(json['missingReceipts'], isEmpty);
      expect(json['dependentCount'], summary.dependentCount);
    }
  });
}
