import 'dart:convert';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

    test('generateCsv writes BOM-prefixed CSV file to temporary directory',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('deduzai_csv_test_');
      const channel = MethodChannel('plugins.flutter.io/path_provider');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getTemporaryDirectory') {
          return tempDir.path;
        }
        return null;
      });

      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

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
    });
  });
}
