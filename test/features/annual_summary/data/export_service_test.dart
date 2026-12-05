import 'dart:convert';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:deduzai/features/search/domain/search_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'pdf_test_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = ExportService();
  const summaryService = AnnualSummaryService();

  late PdfFontBundle fontBundle;

  setUpAll(() {
    ByteData loadFont(String path) {
      final bytes = File(path).readAsBytesSync();
      return ByteData.sublistView(bytes);
    }

    fontBundle = PdfFontBundle(
      regular: loadFont('assets/fonts/Inter-Regular.ttf'),
      semiBold: loadFont('assets/fonts/Inter-SemiBold.ttf'),
      bold: loadFont('assets/fonts/Inter-Bold.ttf'),
    );
  });

  Expense makeExpense({
    required String id,
    required DateTime date,
    required String category,
    required int amountInCents,
    required String description,
    String? beneficiario,
    String? cnpj,
    String? receiptPath,
    String? dependentId,
  }) {
    return Expense(
      id: id,
      date: date,
      category: category,
      amountInCents: amountInCents,
      description: description,
      beneficiario: beneficiario,
      cnpj: cnpj,
      dependentId: dependentId,
      receiptPath: receiptPath,
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  Dependent makeDependent({
    required String id,
    required String name,
    DateTime? deletedAt,
  }) => Dependent(
    id: id,
    name: name,
    relationship: 'FILHO',
    birthDate: DateTime(2016, 4, 10),
    createdAt: DateTime(2025),
    deletedAt: deletedAt,
  );

  Directory mockTemporaryDirectory() {
    final directory = Directory.systemTemp.createTempSync(
      'deduzai_export_test_',
    );
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            channel,
            (call) async =>
                call.method == 'getTemporaryDirectory' ? directory.path : null,
          );
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      directory.deleteSync(recursive: true);
    });
    return directory;
  }

  group('ExportService PDF generation', () {
    final fixedNow = DateTime(2025, 3, 20, 10, 30);

    test(
      'buildPdfBytes generates valid PDF with multiple categories, '
      'education surplus, CNPJ formatting, and unknown category fallback',
      () async {
        final expenses = [
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 2, 10),
            category: 'saude',
            amountInCents: 45000,
            description: 'Consulta cardiologista',
            beneficiario: 'Clínica Coração',
            cnpj: '12345678000190', // 14-digit formatted CNPJ
            receiptPath: '/docs/r1.jpg',
          ),
          makeExpense(
            id: 'e2',
            date: DateTime(2025, 4, 15),
            category: 'saude',
            amountInCents: 20000,
            description: 'Exame de sangue',
            cnpj: '12345', // non-14-digit raw CNPJ
          ),
          makeExpense(
            id: 'e3',
            date: DateTime(2025, 5, 5),
            category: 'educacao',
            amountInCents: 500000, // exceeds 2025 education cap -> surplus
            description: 'Mensalidade faculdade',
            beneficiario: 'Universidade Exemplo',
            receiptPath: '/docs/r3.jpg',
          ),
          makeExpense(
            id: 'e4',
            date: DateTime(2025, 6),
            category: 'previdenciaPrivada',
            amountInCents: 150000,
            description: 'Aporte PGBL',
          ),
          makeExpense(
            id: 'e5',
            date: DateTime(2025, 7, 2),
            category: 'categoria_desconhecida',
            amountInCents: 10000,
            description: 'Categoria desconhecida fallback',
          ),
        ];

        final summary = summaryService.computeSync(expenses, 2025);
        expect(
          summary.categories
              .firstWhere((c) => c.category == DeductionCategory.educacao)
              .surplusInCents,
          isNotNull,
        );

        final bytes = await service.buildPdfBytes(
          summary,
          expenses,
          fixedNow,
          fontBundle,
        );

        expect(bytes, isNotEmpty);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      },
    );

    test('buildPdfBytes handles empty expense list', () async {
      const emptySummary = AnnualSummary(
        fiscalYear: 2025,
        categories: [],
        totalInCents: 0,
        totalDeductibleInCents: 0,
      );

      final bytes = await service.buildPdfBytes(
        emptySummary,
        const [],
        fixedNow,
        fontBundle,
      );

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test(
      'identification is printed only when supplied to that export',
      () async {
        const summary = AnnualSummary(
          fiscalYear: 2025,
          categories: [],
          totalInCents: 0,
          totalDeductibleInCents: 0,
        );
        final initial = await service.buildPdfBytes(
          summary,
          [],
          fixedNow,
          fontBundle,
        );
        final identified = await service.buildPdfBytes(
          summary,
          [],
          fixedNow,
          fontBundle,
          options: const ExportOptions(
            taxpayerName: 'Maria Silva',
            taxpayerCpf: '12345678901',
          ),
        );
        final next = await service.buildPdfBytes(
          summary,
          [],
          fixedNow,
          fontBundle,
        );

        for (final pdf in [initial, next]) {
          final text = readPdfText(pdf).join(' ');
          expect(text, contains('Relatório de Despesas Dedutíveis · IR 2025'));
          expect(text, isNot(contains('CPF:')));
          expect(text, isNot(contains('Contribuinte:')));
        }
        final text = readPdfText(identified).join(' ');
        expect(text, contains('Contribuinte: Maria Silva'));
        expect(text, contains('CPF: 123.456.789-01'));
      },
    );

    test(
      'appendix embeds tall photos, handles unreadable images and skips PDFs',
      () async {
        final directory = mockTemporaryDirectory();
        final validImage = img.encodePng(img.Image(width: 32, height: 2000));
        final imageFile = File('${directory.path}/receipt.png')
          ..writeAsBytesSync(validImage);
        final corruptFile = File('${directory.path}/broken.png')
          ..writeAsBytesSync(validImage.sublist(0, 32));
        final expenses = [
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 2, 10),
            category: 'saude',
            amountInCents: 10000,
            description: 'Exame sintético',
            receiptPath: imageFile.path,
          ),
        ];
        final summary = summaryService.computeSync(expenses, 2025);
        final receipts = {
          'e1': [
            (localPath: imageFile.path, mimeType: 'image/png'),
            (localPath: corruptFile.path, mimeType: 'image/png'),
            (
              localPath: '${directory.path}/missing.jpg',
              mimeType: 'image/jpeg',
            ),
            (
              localPath: '${directory.path}/receipt-document',
              mimeType: 'application/pdf',
            ),
          ],
        };

        final regular = await service.buildPdfBytes(
          summary,
          expenses,
          fixedNow,
          fontBundle,
          receiptsByExpenseId: receipts,
        );
        final appended = await service.buildPdfBytes(
          summary,
          expenses,
          fixedNow,
          fontBundle,
          receiptsByExpenseId: receipts,
          options: const ExportOptions(includeReceiptAppendix: true),
        );

        final text = readPdfText(appended).join(' ');
        expect(readPdfText(regular).join(' '), isNot(contains('Anexo')));
        expect(text, contains('Anexo de Comprovantes Exame sintético'));
        expect('Anexo de Comprovantes'.allMatches(text), hasLength(3));
        expect(text, contains(r'10/02/2025 · Saúde · R$ 100,00'));
        expect(
          'Comprovante indisponível no dispositivo'.allMatches(text),
          hasLength(2),
        );
        final imageObjects = RegExp(r'/Subtype\s*/Image');
        expect(imageObjects.allMatches(latin1.decode(appended)), isNotEmpty);
        expect(imageObjects.allMatches(latin1.decode(regular)), isEmpty);
      },
    );

    test(
      'buildPdfBytes renders PESSOA column and per-person education breakdown '
      'for Titular, active, and soft-deleted dependents',
      () async {
        final activeDep = makeDependent(id: 'dep-a', name: 'Lucas');
        final deletedDep = makeDependent(
          id: 'dep-old',
          name: 'Sofia',
          deletedAt: DateTime(2025, 10),
        );
        final dependentsById = {
          activeDep.id: activeDep,
          deletedDep.id: deletedDep,
        };

        final expenses = [
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 2, 10),
            category: 'educacao',
            amountInCents: 600000,
            description: 'MBA Titular',
          ),
          makeExpense(
            id: 'e2',
            date: DateTime(2025, 3, 15),
            category: 'educacao',
            amountInCents: 200000,
            description: 'Escola Lucas',
            dependentId: activeDep.id,
          ),
          makeExpense(
            id: 'e3',
            date: DateTime(2025, 4, 20),
            category: 'educacao',
            amountInCents: 150000,
            description: 'Curso Sofia',
            dependentId: deletedDep.id,
          ),
        ];

        final summary = summaryService.computeSync(
          expenses,
          2025,
          dependentCount: 1,
          dependentsById: dependentsById,
        );
        final edu = summary.categories.firstWhere(
          (c) => c.category == DeductionCategory.educacao,
        );
        expect(edu.personBreakdowns, hasLength(3));

        final bytes = await service.buildPdfBytes(
          summary,
          expenses,
          fixedNow,
          fontBundle,
          dependentsById: dependentsById,
        );

        expect(bytes, isNotEmpty);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
        final text = readPdfText(bytes).join(' ');
        expect(text, contains('PESSOA'));
        expect(text, contains('Teto individual por pessoa (Educação)'));
        expect(text, contains('Sofia (removido)'));
        expect(text, contains('Dedução por dependentes (1)'));
      },
    );
  });

  group('ExportService CSV generation', () {
    test(
      'buildCsvContent includes UTF-8 BOM, headers with dependente column, '
      'formatting, receipt flags, null fields, and CSV escaping',
      () {
        final activeDep = makeDependent(id: 'dep-a', name: 'Lucas');
        final deletedDep = makeDependent(
          id: 'dep-old',
          name: 'Sofia',
          deletedAt: DateTime(2025, 10),
        );
        final dependentsById = {
          activeDep.id: activeDep,
          deletedDep.id: deletedDep,
        };

        final expenses = [
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 2, 10),
            category: 'saude',
            amountInCents: 12345,
            description: 'Consulta, Dr. "Silva"',
            beneficiario: 'Clínica Vida',
            cnpj: '12345678000190',
            receiptPath: '/docs/r1.jpg',
          ),
          makeExpense(
            id: 'e2',
            date: DateTime(2025, 8, 5),
            category: 'educacao',
            amountInCents: 100000,
            description: 'Mensalidade escolar',
            dependentId: activeDep.id,
          ),
          makeExpense(
            id: 'e3',
            date: DateTime(2025, 9),
            category: 'unknown_cat',
            amountInCents: 50,
            description: 'Fallback',
            dependentId: deletedDep.id,
          ),
          makeExpense(
            id: 'e4',
            date: DateTime(2025, 10),
            category: 'saude',
            amountInCents: 8000,
            description: 'Exame órfão',
            dependentId: 'dep-missing',
          ),
        ];

        final content = service.buildCsvContent(
          expenses,
          dependentsById: dependentsById,
        );

        expect(content.startsWith('\uFEFF'), isTrue);

        final withoutBom = content.substring(1);
        final lines = LineSplitter.split(withoutBom).toList();
        expect(lines, hasLength(5));
        expect(
          lines[0],
          'data,categoria,dependente,beneficiario,cnpj,valor,descricao,'
          'tem_comprovante',
        );
        expect(
          lines[1],
          const [
            '2025-02-10',
            'Saúde',
            'Titular',
            'Clínica Vida',
            '12345678000190',
            '123.45',
            '"Consulta, Dr. ""Silva"""',
            'sim',
          ].join(','),
        );
        expect(
          lines[2],
          '2025-08-05,Educação,Lucas,,,1000.00,Mensalidade escolar,nao',
        );
        expect(
          lines[3],
          '2025-09-01,Saúde,Sofia,,,0.50,Fallback,nao',
        );
        expect(
          lines[4],
          '2025-10-01,Saúde,Dependente removido,,,80.00,Exame órfão,nao',
        );
      },
    );

    test(
      'generateCsv writes BOM-prefixed CSV file to temporary directory',
      () async {
        mockTemporaryDirectory();

        final expenses = [
          makeExpense(
            id: 'e1',
            date: DateTime(2025, 5, 12),
            category: 'saude',
            amountInCents: 25000,
            description: 'Fisioterapia',
            beneficiario: 'Fisio Plus',
            cnpj: '98765432000110',
            receiptPath: '/docs/fisio.jpg',
          ),
        ];

        final file = await service.generateCsv(expenses, 2025);

        expect(file.existsSync(), isTrue);
        final fileName = file.uri.pathSegments.last;
        expect(
          fileName,
          matches(RegExp(r'^DeduzAi_IR_2025_\d{8}_\d{6}\.csv$')),
        );
        final rawBytes = file.readAsBytesSync();
        expect(rawBytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
        expect(
          utf8.decode(rawBytes.sublist(3)),
          service.buildCsvContent(expenses).substring(1),
        );
      },
    );
  });

  test(
    'annual CSV and PDF resolve recorded, legacy and absent receipts',
    () async {
      mockTemporaryDirectory();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final export = ExportService(receiptDao: db.receiptDao);
      final expenses = [
        for (final (id, receiptPath) in [
          ('recorded', null),
          ('legacy', '/synthetic/legacy.jpg'),
          ('absent', null),
        ])
          makeExpense(
            id: id,
            date: DateTime(2025, 2, 10),
            category: 'saude',
            amountInCents: 1000,
            description: id,
            receiptPath: receiptPath,
          ),
      ];
      await db.into(db.expenses).insert(expenses.first);
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'r1',
          expenseId: 'recorded',
          localPath: '/synthetic/receipt.jpg',
          createdAt: DateTime(2025, 2, 10),
        ),
      );

      final csv = await export.generateCsv(expenses, 2025);
      final rows = LineSplitter.split(await csv.readAsString()).skip(1);
      expect(rows.map((row) => row.split(',').last), ['sim', 'sim', 'nao']);

      final pdf = await export.generatePdf(
        summaryService.computeSync(expenses, 2025),
        expenses,
      );
      final text = readPdfText(await pdf.readAsBytes());
      expect(text, contains('COMP.'));
      final pdfRows = text.skip(text.indexOf('COMP.') + 1);
      expect(pdfRows.where((run) => run == 'S' || run == 'N'), ['S', 'S', 'N']);
    },
  );

  test(
    'monthly exports include active expenses from the selected month only',
    () async {
      mockTemporaryDirectory();
      final expenses = [
        for (final (description, month, day, amount) in [
          ('fevereiro', 2, 1, 10000),
          ('março-antigo', 3, 1, 5000),
          ('março-recente', 3, 31, 10000),
          ('março-excluído', 3, 20, 1000),
          ('abril', 4, 1, 1000),
        ])
          makeExpense(
            id: description,
            date: DateTime(2026, month, day),
            category: 'saude',
            amountInCents: amount,
            description: description,
          ),
      ];
      expenses[3] = expenses[3].copyWith(
        deletedAt: Value(DateTime(2026, 3, 20)),
      );
      final summary = const MonthlySummaryService(summaryService)
          .computeMonthly(
            monthExpenses: expenses.sublist(1, 3),
            prevMonthExpenses: [expenses.first],
            yearToDateExpenses: expenses.take(3).toList(),
            year: 2026,
            month: 3,
          );

      final csv = await service.generateMonthlyCsv(summary, expenses);
      final pdf = await service.generateMonthlyPdf(summary, expenses);
      final filename = RegExp(
        r'^DeduzAi_Mensal_2026-03_\d{8}_\d{6}\.(csv|pdf)$',
      );
      expect(csv.uri.pathSegments.last, matches(filename));
      expect(pdf.uri.pathSegments.last, matches(filename));
      final csvBytes = await csv.readAsBytes();
      expect(csvBytes.take(3), [0xEF, 0xBB, 0xBF]);
      final rows = LineSplitter.split(
        utf8.decode(csvBytes.sublist(3)),
      ).toList();
      expect(rows, [
        'data,categoria,beneficiario,cnpj,valor,descricao,tem_comprovante',
        '2026-03-31,Saúde,,,100.00,março-recente,nao',
        '2026-03-01,Saúde,,,50.00,março-antigo,nao',
      ]);

      final bytes = await pdf.readAsBytes();
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      final text = readPdfText(bytes).join(' ');
      expect(text, contains('Relatório Mensal · Março/2026'));
      expect(text, contains('Variação vs. mês anterior +50,0%'));
      expect(text, contains(r'Total Saúde: R$ 150,00'));
      expect(text, contains(r'Total do Mês R$ 150,00'));
      expect(
        text.indexOf('março-recente'),
        lessThan(text.indexOf('março-antigo')),
      );
      for (final excluded in ['fevereiro', 'abril', 'março-excluído', 'CPF:']) {
        expect(text, isNot(contains(excluded)));
      }
    },
  );

  test(
    'search exports preserve the filtered result and its active sort',
    () async {
      mockTemporaryDirectory();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      for (final (id, month, category, amount) in [
        ('Curso B', 3, 'educacao', 5000),
        ('Curso A', 1, 'educacao', 20000),
        ('Exame fora do filtro', 2, 'saude', 30000),
      ]) {
        await db
            .into(db.expenses)
            .insert(
              makeExpense(
                id: id,
                date: DateTime(2025, month),
                category: category,
                amountInCents: amount,
                description: id,
              ),
            );
      }
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'r1',
          expenseId: 'Curso A',
          localPath: '/synthetic/certificate.pdf',
          mimeType: const Value('application/pdf'),
          createdAt: DateTime(2025, 1, 2),
        ),
      );
      const filter = SearchFilter(
        query: 'Curso',
        categories: [DeductionCategory.educacao],
        sortOrder: SearchSortOrder.amountDesc,
      );
      final results = await SearchService(
        db.expenseDao,
        db.receiptDao,
      ).searchExpenses(filter);
      final export = ExportService(receiptDao: db.receiptDao);
      final csv = await export.generateSearchCsv(results);
      final pdf = await export.generateSearchPdf(filter, results);
      final filename = RegExp(r'^DeduzAi_Busca_\d{8}_\d{6}\.(csv|pdf)$');
      expect(csv.uri.pathSegments.last, matches(filename));
      expect(pdf.uri.pathSegments.last, matches(filename));
      final csvBytes = await csv.readAsBytes();
      expect(csvBytes.take(3), [0xEF, 0xBB, 0xBF]);
      final rows = LineSplitter.split(
        utf8.decode(csvBytes.sublist(3)),
      ).toList();
      expect(rows, [
        'data,categoria,beneficiario,cnpj,valor,descricao,tem_comprovante',
        '2025-01-01,Educação,,,200.00,Curso A,sim',
        '2025-03-01,Educação,,,50.00,Curso B,nao',
      ]);

      final bytes = await pdf.readAsBytes();
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      final text = readPdfText(bytes).join(' ');
      expect(text, contains('Filtros aplicados Busca: "Curso"'));
      expect(text, contains('Categorias: Educação Ordenação: Valor (maior)'));
      expect(text, contains('CATEGORIA'));
      expect(text, contains(r'Total Filtrado R$ 250,00'));
      expect(text, contains(r'Educação Curso A R$ 200,00 S'));
      expect(text, contains(r'Educação Curso B R$ 50,00 N'));
      expect(text.indexOf('Curso A'), lessThan(text.indexOf('Curso B')));
      expect(text, isNot(contains('Exame fora do filtro')));
      expect(text, isNot(contains('CPF:')));
    },
  );
}
