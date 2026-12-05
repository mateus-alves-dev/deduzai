import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/receipt_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/dependent_label.dart';
import 'package:deduzai/core/domain/models/search_filter.dart';
import 'package:deduzai/features/annual_summary/data/export_filename_helper.dart';
import 'package:deduzai/features/annual_summary/data/export_files.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/search_filter_summary_formatter.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'export_service.g.dart';

@riverpod
ExportService exportService(Ref ref) =>
    ExportService(receiptDao: ref.watch(receiptDaoProvider));

typedef ExportReceipt = ({String localPath, String? mimeType});

typedef _PeriodPdfInput = ({
  List<Expense> expenses,
  DateTime generatedAt,
  PdfFontBundle fontBundle,
  Set<String> expenseIdsWithReceipts,
});

typedef _ExpenseTableColumn = ({
  String title,
  double width,
  String Function(Expense expense) value,
});

/// Font bytes loaded from assets, passed to the background isolate.
class PdfFontBundle {
  /// Creates a bundle of font byte data for PDF generation.
  const PdfFontBundle({
    required this.regular,
    required this.semiBold,
    required this.bold,
  });

  /// Regular weight font bytes.
  final ByteData regular;

  /// SemiBold weight font bytes.
  final ByteData semiBold;

  /// Bold weight font bytes.
  final ByteData bold;

  static Future<PdfFontBundle> load() async => PdfFontBundle(
    regular: await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
    semiBold: await rootBundle.load('assets/fonts/Inter-SemiBold.ttf'),
    bold: await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
  );
}

/// Resolved [pw.Font] instances created inside the isolate.
class _PdfFonts {
  _PdfFonts(PdfFontBundle bundle)
    : regular = pw.Font.ttf(bundle.regular),
      semiBold = pw.Font.ttf(bundle.semiBold),
      bold = pw.Font.ttf(bundle.bold);

  final pw.Font regular;
  final pw.Font semiBold;
  final pw.Font bold;
}

/// Top-level function for [compute] — builds PDF bytes in a background isolate.
Future<Uint8List> _buildPdfInIsolate(
  ({
    AnnualSummary summary,
    List<Expense> expenses,
    DateTime now,
    PdfFontBundle fonts,
    Map<String, Dependent> dependentsById,
    Map<String, List<ExportReceipt>> receiptsByExpenseId,
    ExportOptions options,
  })
  request,
) {
  return const ExportService().buildPdfBytes(
    request.summary,
    request.expenses,
    request.now,
    request.fonts,
    dependentsById: request.dependentsById,
    receiptsByExpenseId: request.receiptsByExpenseId,
    options: request.options,
  );
}

Future<Uint8List> _buildMonthlyPdfInIsolate(
  (MonthlySummary, _PeriodPdfInput) request,
) async {
  await initializeDateFormatting('pt_BR');
  return const ExportService()._buildMonthlyPdf(request.$1, request.$2);
}

Future<Uint8List> _buildSearchPdfInIsolate(
  (SearchFilter, _PeriodPdfInput) request,
) => const ExportService()._buildSearchPdf(request.$1, request.$2);

Uint8List _buildCsvInIsolate(
  ({
    List<Expense> expenses,
    Set<String> expenseIdsWithReceipts,
    Map<String, Dependent> dependentsById,
    bool includeDependentColumn,
  })
  request,
) => utf8.encode(
  const ExportService().buildCsvContent(
    request.expenses,
    dependentsById: request.dependentsById,
    expenseIdsWithReceipts: request.expenseIdsWithReceipts,
    includeDependentColumn: request.includeDependentColumn,
  ),
);

/// Generates annual, monthly and search PDF and CSV exports.
class ExportService {
  const ExportService({ReceiptDao? receiptDao}) : _receiptDao = receiptDao;

  final ReceiptDao? _receiptDao;

  static final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _monthKey = DateFormat('yyyy-MM', 'en_US');
  static final _percentFormat = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 1,
  );
  static const _pageMargin = pw.EdgeInsets.symmetric(
    horizontal: 40,
    vertical: 36,
  );

  // ── Design tokens ────────────────────────────────────────────────────────

  static final _green800 = PdfColor.fromHex('#2E7D32');
  static final _green700 = PdfColor.fromHex('#388E3C');
  static final _green50 = PdfColor.fromHex('#E8F5E9');
  static final _grey50 = PdfColor.fromHex('#FAFAFA');
  static final _grey100 = PdfColor.fromHex('#F5F5F5');
  static final _grey200 = PdfColor.fromHex('#EEEEEE');
  static final _grey500 = PdfColor.fromHex('#9E9E9E');
  static final _textPrimary = PdfColor.fromHex('#212121');
  static final _textSecondary = PdfColor.fromHex('#757575');
  static final _amber700 = PdfColor.fromHex('#FFA000');

  /// Color for each [DeductionCategory] — used in section badges.
  static final _categoryColors = <DeductionCategory, PdfColor>{
    DeductionCategory.saude: PdfColor.fromHex('#E53935'),
    DeductionCategory.educacao: PdfColor.fromHex('#1E88E5'),
    DeductionCategory.pensaoAlimenticia: PdfColor.fromHex('#8E24AA'),
    DeductionCategory.previdenciaPrivada: PdfColor.fromHex('#00897B'),
    DeductionCategory.dependentes: PdfColor.fromHex('#F4511E'),
    DeductionCategory.previdenciaSocial: PdfColor.fromHex('#3949AB'),
    DeductionCategory.doacoesIncentivadas: PdfColor.fromHex('#D81B60'),
    DeductionCategory.livroCaixa: PdfColor.fromHex('#6D4C41'),
  };

  /// First letter of each category label for the badge.
  static String _categoryInitial(DeductionCategory cat) =>
      cat.label[0].toUpperCase();

  /// Loads attachment records in one query and retains legacy receipt paths.
  Future<Map<String, List<ExportReceipt>>> resolveReceipts(
    List<Expense> expenses,
  ) async {
    final records = await _receiptDao?.getReceiptsByExpenseIds([
      for (final expense in expenses) expense.id,
    ]);
    final resolved = <String, List<ExportReceipt>>{};
    for (final expense in expenses) {
      final receipts = [
        for (final receipt in records?[expense.id] ?? const <Receipt>[])
          (localPath: receipt.localPath, mimeType: receipt.mimeType),
      ];
      _appendLegacyReceipt(expense, receipts);
      if (receipts.isNotEmpty) resolved[expense.id] = receipts;
    }
    return resolved;
  }

  static void _appendLegacyReceipt(
    Expense expense,
    List<ExportReceipt> receipts,
  ) {
    final legacyPath = expense.receiptPath;
    if (legacyPath != null &&
        legacyPath.trim().isNotEmpty &&
        !receipts.any((receipt) => receipt.localPath == legacyPath)) {
      receipts.add((localPath: legacyPath, mimeType: null));
    }
  }

  static bool _hasReceipt(
    Expense expense,
    Set<String> expenseIdsWithReceipts,
  ) =>
      expenseIdsWithReceipts.contains(expense.id) ||
      (expense.receiptPath?.trim().isNotEmpty ?? false);

  // ── PDF generation ───────────────────────────────────────────────────────

  /// Generates a PDF report and saves it to the temp directory.
  ///
  /// Font assets are loaded from the bundle and passed to a background
  /// isolate via [compute] so the UI stays responsive.
  Future<File> generatePdf(
    AnnualSummary summary,
    List<Expense> expenses, {
    Map<String, Dependent> dependentsById = const {},
    ExportOptions options = const ExportOptions(),
  }) async {
    final now = DateTime.now();
    final receipts = await resolveReceipts(expenses);
    final bytes = await compute(
      _buildPdfInIsolate,
      (
        summary: summary,
        expenses: expenses,
        now: now,
        fonts: await PdfFontBundle.load(),
        dependentsById: dependentsById,
        receiptsByExpenseId: receipts,
        options: options,
      ),
    );
    final timestamp = ExportFilenameHelper.timestamp(now);
    return writeTemporaryExport(
      'DeduzAi_IR_${summary.fiscalYear}_$timestamp.pdf',
      bytes,
    );
  }

  /// Builds the PDF document bytes (called from isolate).
  Future<Uint8List> buildPdfBytes(
    AnnualSummary summary,
    List<Expense> expenses,
    DateTime now,
    PdfFontBundle fontBundle, {
    Map<String, Dependent> dependentsById = const {},
    Map<String, List<ExportReceipt>> receiptsByExpenseId = const {},
    ExportOptions options = const ExportOptions(),
  }) async {
    final fonts = _PdfFonts(fontBundle);
    final doc = _pdfDocument(fonts);
    final groupedByCategory = _groupByCategory(expenses);
    final expenseIdsWithReceipts = receiptsByExpenseId.keys.toSet();

    _addReportPages(
      doc,
      now,
      fonts,
      subtitle: 'Relatório de Despesas Dedutíveis · IR ${summary.fiscalYear}',
      options: options,
      stats: [
        ('Despesas', expenses.length.toString()),
        ('Categorias', summary.categories.length.toString()),
        ('Total Gasto', _formatCurrency(summary.totalInCents)),
        ('Total Dedutível', _formatCurrency(summary.totalDeductibleInCents)),
      ],
      expenseCount: expenses.length,
      body: [
        ..._buildCategorySections(
          summary.categories,
          groupedByCategory,
          fonts,
          expenseIdsWithReceipts,
          annualDependents: dependentsById,
        ),
        if (summary.dependentCount > 0)
          _buildDependentDeduction(summary, fonts),
        pw.SizedBox(height: 20),
        _buildTotalRow(
          'Total Dedutível Geral',
          summary.totalDeductibleInCents,
          fonts,
        ),
      ],
    );

    if (options.includeReceiptAppendix) {
      _addReceiptAppendix(
        doc,
        [
          for (final category in summary.categories)
            ...?groupedByCategory[category.category],
        ],
        receiptsByExpenseId,
        now,
        fonts,
      );
    }

    return doc.save();
  }

  /// Generates both period formats from the selected month's active expenses.
  Future<File> generateMonthlyCsv(
    MonthlySummary summary,
    List<Expense> expenses,
  ) {
    final scoped = _expensesInMonth(expenses, summary.year, summary.month);
    final period = _monthKey.format(DateTime(summary.year, summary.month));
    final timestamp = ExportFilenameHelper.timestamp(DateTime.now());
    return _generateCsv(
      scoped,
      'DeduzAi_Mensal_${period}_$timestamp.csv',
      includeDependentColumn: false,
    );
  }

  Future<File> generateMonthlyPdf(
    MonthlySummary summary,
    List<Expense> expenses,
  ) async {
    final scoped = _expensesInMonth(expenses, summary.year, summary.month);
    final input = await _preparePeriodPdf(scoped);
    final bytes = await compute(_buildMonthlyPdfInIsolate, (summary, input));
    final period = _monthKey.format(DateTime(summary.year, summary.month));
    final timestamp = ExportFilenameHelper.timestamp(input.generatedAt);
    return writeTemporaryExport(
      'DeduzAi_Mensal_${period}_$timestamp.pdf',
      bytes,
    );
  }

  Future<File> generateSearchCsv(List<Expense> expenses) {
    final timestamp = ExportFilenameHelper.timestamp(DateTime.now());
    return _generateCsv(
      expenses,
      'DeduzAi_Busca_$timestamp.csv',
      includeDependentColumn: false,
    );
  }

  Future<File> generateSearchPdf(
    SearchFilter filter,
    List<Expense> expenses,
  ) async {
    final input = await _preparePeriodPdf(expenses);
    final bytes = await compute(_buildSearchPdfInIsolate, (filter, input));
    final timestamp = ExportFilenameHelper.timestamp(input.generatedAt);
    return writeTemporaryExport('DeduzAi_Busca_$timestamp.pdf', bytes);
  }

  List<Expense> _expensesInMonth(List<Expense> expenses, int year, int month) =>
      expenses
          .where(
            (expense) =>
                expense.deletedAt == null &&
                expense.date.year == year &&
                expense.date.month == month,
          )
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  Future<_PeriodPdfInput> _preparePeriodPdf(List<Expense> expenses) async {
    final generatedAt = DateTime.now();
    final receipts = await resolveReceipts(expenses);
    return (
      expenses: expenses,
      generatedAt: generatedAt,
      fontBundle: await PdfFontBundle.load(),
      expenseIdsWithReceipts: receipts.keys.toSet(),
    );
  }

  Future<Uint8List> _buildMonthlyPdf(
    MonthlySummary summary,
    _PeriodPdfInput input,
  ) {
    final fonts = _PdfFonts(input.fontBundle);
    final doc = _pdfDocument(fonts);
    final month = DateFormat('MMMM/yyyy', 'pt_BR').format(
      DateTime(summary.year, summary.month),
    );
    final period = '${month[0].toUpperCase()}${month.substring(1)}';
    final percent = summary.percentChangeVsPrev;
    final stats = [
      ('Despesas', input.expenses.length.toString()),
      ('Categorias', summary.categories.length.toString()),
      if (percent != null)
        (
          'Variação vs. mês anterior',
          '${percent > 0 ? '+' : ''}${_percentFormat.format(percent)}%',
        ),
      ('Total do Mês', _formatCurrency(summary.totalInCents)),
    ];

    _addReportPages(
      doc,
      input.generatedAt,
      fonts,
      subtitle: 'Relatório Mensal · $period',
      stats: stats,
      expenseCount: input.expenses.length,
      body: [
        ..._buildCategorySections(
          summary.categories,
          _groupByCategory(input.expenses),
          fonts,
          input.expenseIdsWithReceipts,
        ),
        _buildTotalRow('Total do Mês', summary.totalInCents, fonts),
      ],
    );
    return doc.save();
  }

  Future<Uint8List> _buildSearchPdf(
    SearchFilter filter,
    _PeriodPdfInput input,
  ) {
    final fonts = _PdfFonts(input.fontBundle);
    final doc = _pdfDocument(fonts);
    final total = input.expenses.fold(0, (sum, e) => sum + e.amountInCents);
    final filters = SearchFilterSummaryFormatter.format(filter);

    _addReportPages(
      doc,
      input.generatedAt,
      fonts,
      subtitle: 'Relatório de Busca',
      stats: [
        ('Despesas encontradas', input.expenses.length.toString()),
        ('Total Filtrado', _formatCurrency(total)),
      ],
      expenseCount: input.expenses.length,
      body: [
        pw.Container(
          color: _grey50,
          padding: const pw.EdgeInsets.all(10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Filtros aplicados',
                style: pw.TextStyle(font: fonts.semiBold, fontSize: 10),
              ),
              pw.SizedBox(height: 4),
              for (final line in filters)
                pw.Text(line, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
        pw.SizedBox(height: 8),
        _buildExpenseTable(
          input.expenses,
          fonts,
          _green700,
          input.expenseIdsWithReceipts,
          extraColumn: (
            title: 'CATEGORIA',
            width: 105,
            value: (expense) => ExportFilenameHelper.categoryOf(expense).label,
          ),
        ),
        pw.SizedBox(height: 18),
        _buildTotalRow('Total Filtrado', total, fonts),
      ],
    );
    return doc.save();
  }

  static String _formatCurrency(int cents) =>
      _currencyFormat.format(cents / 100);

  Map<DeductionCategory, List<Expense>> _groupByCategory(
    List<Expense> expenses,
  ) {
    final grouped = <DeductionCategory, List<Expense>>{};
    for (final expense in expenses) {
      grouped
          .putIfAbsent(ExportFilenameHelper.categoryOf(expense), () => [])
          .add(expense);
    }
    return grouped;
  }

  pw.Document _pdfDocument(_PdfFonts fonts) => pw.Document(
    theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
  );

  void _addReportPages(
    pw.Document doc,
    DateTime generatedAt,
    _PdfFonts fonts, {
    required String subtitle,
    required List<(String, String)> stats,
    required int expenseCount,
    required List<pw.Widget> body,
    ExportOptions options = const ExportOptions(),
  }) {
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _pageMargin,
        maxPages: expenseCount + 20,
        header: (_) => _buildPdfHeader(
          subtitle: subtitle,
          generatedAt: generatedAt,
          fonts: fonts,
          quickStats: _buildQuickStats(stats, fonts),
          options: options,
        ),
        footer: (context) => _buildPdfFooter(context, generatedAt, fonts),
        build: (_) => body,
      ),
    );
  }

  void _addReceiptAppendix(
    pw.Document document,
    List<Expense> expenses,
    Map<String, List<ExportReceipt>> receiptsByExpenseId,
    DateTime generatedAt,
    _PdfFonts fonts,
  ) {
    var addedPage = false;
    for (final expense in expenses) {
      final receipts = [...?receiptsByExpenseId[expense.id]];
      _appendLegacyReceipt(expense, receipts);
      for (final receipt in receipts) {
        final extension = ExportFilenameHelper.receiptExtension(
          receipt.localPath,
          mimeType: receipt.mimeType,
        );
        if (extension == 'pdf') continue;
        final image = _loadReceiptImage(receipt.localPath);
        _addAppendixPage(
          document,
          generatedAt,
          fonts,
          expense: expense,
          image: image,
        );
        addedPage = true;
      }
    }

    if (!addedPage) _addAppendixPage(document, generatedAt, fonts);
  }

  pw.ImageProvider? _loadReceiptImage(String localPath) {
    try {
      final bytes = File(localPath).readAsBytesSync();
      final decoder = img.findDecoderForData(bytes);
      // Decode the full frame here so malformed data fails before PDF layout.
      final decoded = decoder?.decode(bytes, frame: 0);
      if (decoded == null) return null;
      if (decoder is img.JpegDecoder) return pw.MemoryImage(bytes);

      final oriented = decoded.exif.imageIfd.hasOrientation
          ? img.bakeOrientation(decoded)
          : decoded;
      const maxPixels = 1600;
      if (oriented.width <= maxPixels && oriented.height <= maxPixels) {
        return pw.ImageImage(oriented);
      }
      final landscape = oriented.width >= oriented.height;
      return pw.ImageImage(
        img.copyResize(
          oriented,
          width: landscape ? maxPixels : null,
          height: landscape ? null : maxPixels,
          interpolation: img.Interpolation.average,
        ),
      );
    } on Object {
      // Some image decoders throw on malformed input, even after header checks.
      return null;
    }
  }

  void _addAppendixPage(
    pw.Document document,
    DateTime generatedAt,
    _PdfFonts fonts, {
    Expense? expense,
    pw.ImageProvider? image,
  }) {
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: _pageMargin,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Anexo de Comprovantes',
              style: pw.TextStyle(
                font: fonts.bold,
                fontSize: 18,
                color: _green800,
              ),
            ),
            pw.SizedBox(height: 12),
            if (expense == null)
              pw.Text('Nenhum comprovante em imagem.')
            else ...[
              pw.Text(
                ExportFilenameHelper.expenseLabel(expense),
                style: pw.TextStyle(font: fonts.semiBold, fontSize: 12),
                maxLines: 4,
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '${_dateFormat.format(expense.date)} · '
                '${ExportFilenameHelper.categoryOf(expense).label} · '
                '${_currencyFormat.format(expense.amountInCents / 100)}',
                style: pw.TextStyle(font: fonts.regular, fontSize: 10),
              ),
              pw.SizedBox(height: 12),
              if (image == null)
                pw.Text('Comprovante indisponível no dispositivo')
              else
                pw.Container(
                  constraints: const pw.BoxConstraints(maxHeight: 520),
                  child: pw.Image(image),
                ),
            ],
            pw.Spacer(),
            _buildPdfFooter(context, generatedAt, fonts),
          ],
        ),
      ),
    );
  }

  // ── CSV generation ───────────────────────────────────────────────────────

  /// Builds the full CSV content string (including UTF-8 BOM for Excel).
  String buildCsvContent(
    List<Expense> expenses, {
    Map<String, Dependent> dependentsById = const {},
    Set<String> expenseIdsWithReceipts = const {},
    bool includeDependentColumn = true,
  }) {
    final rows = <List<dynamic>>[
      [
        'data',
        'categoria',
        if (includeDependentColumn) 'dependente',
        'beneficiario',
        'cnpj',
        'valor',
        'descricao',
        'tem_comprovante',
      ],
      ...expenses.map((e) {
        final amountReais = e.amountInCents / 100;
        return [
          ExportFilenameHelper.isoDate(e.date),
          ExportFilenameHelper.categoryOf(e).label,
          if (includeDependentColumn)
            resolveDependentLabel(
              e.dependentId,
              dependentsById,
              markDeleted: false,
            ),
          e.beneficiario ?? '',
          e.cnpj ?? '',
          amountReais.toStringAsFixed(2),
          e.description,
          if (_hasReceipt(e, expenseIdsWithReceipts)) 'sim' else 'nao',
        ];
      }),
    ];

    final csvContent = const CsvEncoder().convert(rows);
    // UTF-8 BOM for Excel compatibility (Spec 5.4)
    const bom = '\uFEFF';
    return '$bom$csvContent';
  }

  /// Generates a CSV export and saves it to the temp directory.
  ///
  /// Returns the generated [File]. Share it via `share_plus`.
  Future<File> generateCsv(
    List<Expense> expenses,
    int fiscalYear, {
    Map<String, Dependent> dependentsById = const {},
  }) {
    final timestamp = ExportFilenameHelper.timestamp(DateTime.now());
    return _generateCsv(
      expenses,
      'DeduzAi_IR_${fiscalYear}_$timestamp.csv',
      dependentsById: dependentsById,
    );
  }

  Future<File> _generateCsv(
    List<Expense> expenses,
    String name, {
    Map<String, Dependent> dependentsById = const {},
    bool includeDependentColumn = true,
  }) async {
    final receipts = await resolveReceipts(expenses);
    final content = await compute(
      _buildCsvInIsolate,
      (
        expenses: expenses,
        dependentsById: dependentsById,
        expenseIdsWithReceipts: receipts.keys.toSet(),
        includeDependentColumn: includeDependentColumn,
      ),
    );
    return writeTemporaryExport(name, content);
  }

  // ── PDF header ───────────────────────────────────────────────────────────

  pw.Widget _buildPdfHeader({
    required String subtitle,
    required DateTime generatedAt,
    required _PdfFonts fonts,
    required pw.Widget quickStats,
    ExportOptions options = const ExportOptions(),
  }) {
    final name = options.taxpayerName?.trim();
    final cpf = ExportFilenameHelper.formatCpf(options.taxpayerCpf);
    final detailsStyle = pw.TextStyle(
      font: fonts.regular,
      fontSize: 8.5,
      color: _grey500,
    );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Thick green accent bar
        pw.Container(
          height: 6,
          decoration: pw.BoxDecoration(
            color: _green800,
            borderRadius: pw.BorderRadius.circular(3),
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 3,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DeduzAí',
                    style: pw.TextStyle(
                      font: fonts.bold,
                      fontSize: 22,
                      color: _green800,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    subtitle,
                    style: pw.TextStyle(
                      font: fonts.regular,
                      fontSize: 10,
                      color: _textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Gerado em ${_dateFormat.format(generatedAt)}',
                    style: detailsStyle,
                  ),
                  if (name != null && name.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Contribuinte: $name',
                      style: detailsStyle,
                      textAlign: pw.TextAlign.right,
                    ),
                  ],
                  if (cpf != null) ...[
                    pw.SizedBox(height: 2),
                    pw.Text('CPF: $cpf', style: detailsStyle),
                  ],
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        // Summary quick-stats bar
        quickStats,
        pw.SizedBox(height: 12),
        pw.Divider(thickness: 0.5, color: _grey200),
        pw.SizedBox(height: 8),
      ],
    );
  }

  pw.Widget _buildQuickStats(List<(String, String)> stats, _PdfFonts fonts) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: pw.BoxDecoration(
        color: _green50,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          for (final (index, (label, value)) in stats.indexed) ...[
            if (index > 0) _statDivider(),
            _statCell(
              label,
              value,
              fonts,
              valueColor: index == stats.length - 1 ? _green800 : null,
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _statCell(
    String label,
    String value,
    _PdfFonts fonts, {
    PdfColor? valueColor,
  }) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            font: fonts.regular,
            fontSize: 7.5,
            color: _textSecondary,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          style: pw.TextStyle(
            font: fonts.semiBold,
            fontSize: 10,
            color: valueColor ?? _textPrimary,
          ),
        ),
      ],
    );
  }

  pw.Widget _statDivider() {
    return pw.Container(
      width: 0.5,
      height: 24,
      color: _grey200,
    );
  }

  // ── PDF footer ───────────────────────────────────────────────────────────

  pw.Widget _buildPdfFooter(
    pw.Context ctx,
    DateTime generatedAt,
    _PdfFonts fonts,
  ) {
    return pw.Column(
      children: [
        pw.Divider(thickness: 0.5, color: _grey200),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'DeduzAí · ${_dateFormat.format(generatedAt)} · '
              'Guarde os comprovantes originais por no mínimo 5 anos.',
              style: pw.TextStyle(
                font: fonts.regular,
                fontSize: 7.5,
                color: _grey500,
              ),
            ),
            pw.Text(
              'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
              style: pw.TextStyle(
                font: fonts.regular,
                fontSize: 7.5,
                color: _grey500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Category sections ────────────────────────────────────────────────────

  List<pw.Widget> _buildCategorySections(
    List<CategorySummary> categories,
    Map<DeductionCategory, List<Expense>> grouped,
    _PdfFonts fonts,
    Set<String> expenseIdsWithReceipts, {
    Map<String, Dependent>? annualDependents,
  }) {
    final widgets = <pw.Widget>[];
    final personColumn = annualDependents == null
        ? null
        : (
            title: 'PESSOA',
            width: 82.0,
            value: (Expense expense) => resolveDependentLabel(
              expense.dependentId,
              annualDependents,
              markDeleted: false,
            ),
          );

    for (final categorySummary in categories) {
      final categoryExpenses = grouped[categorySummary.category] ?? [];
      final catColor = _categoryColors[categorySummary.category] ?? _green700;
      final subtotalFormatted = _currencyFormat.format(
        categorySummary.totalInCents / 100,
      );
      final deductibleFmt = _currencyFormat.format(
        categorySummary.deductibleInCents / 100,
      );

      // ── Category heading with colored badge ──
      widgets
        ..add(
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 4),
            child: pw.Row(
              children: [
                // Colored circle badge with initial
                pw.Container(
                  width: 22,
                  height: 22,
                  decoration: pw.BoxDecoration(
                    color: catColor,
                    shape: pw.BoxShape.circle,
                  ),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    _categoryInitial(categorySummary.category),
                    style: pw.TextStyle(
                      font: fonts.bold,
                      fontSize: 10,
                      color: PdfColors.white,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(
                    categorySummary.category.label,
                    style: pw.TextStyle(
                      font: fonts.semiBold,
                      fontSize: 12,
                      color: _textPrimary,
                    ),
                  ),
                ),
                pw.Text(
                  '${categorySummary.count} '
                  '${categorySummary.count == 1 ? 'despesa' : 'despesas'}',
                  style: pw.TextStyle(
                    font: fonts.regular,
                    fontSize: 8,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
        )
        ..add(pw.SizedBox(height: 8))
        ..add(
          _buildExpenseTable(
            categoryExpenses,
            fonts,
            catColor,
            expenseIdsWithReceipts,
            extraColumn: personColumn,
          ),
        )
        ..add(pw.SizedBox(height: 6));

      if (annualDependents != null &&
          categorySummary.personBreakdowns.isNotEmpty) {
        widgets
          ..add(_buildPersonBreakdownBlock(categorySummary, fonts))
          ..add(pw.SizedBox(height: 6));
      }

      // ── Subtotal box ──
      widgets
        ..add(
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: pw.BoxDecoration(
                color: _grey100,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total '
                    '${categorySummary.category.label}: '
                    '$subtotalFormatted',
                    style: pw.TextStyle(
                      font: fonts.semiBold,
                      fontSize: 9.5,
                      color: _textPrimary,
                    ),
                  ),
                  if (annualDependents != null &&
                      categorySummary.surplusInCents != null) ...[
                    pw.SizedBox(height: 3),
                    pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        pw.Text(
                          'Dedutível: $deductibleFmt',
                          style: pw.TextStyle(
                            font: fonts.regular,
                            fontSize: 8,
                            color: _textSecondary,
                          ),
                        ),
                        pw.SizedBox(width: 8),
                        _surplusBadge(
                          categorySummary.surplusInCents!,
                          fonts,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        )
        ..add(pw.SizedBox(height: 18));
    }

    return widgets;
  }

  pw.Widget _buildPersonBreakdownBlock(
    CategorySummary categorySummary,
    _PdfFonts fonts,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: pw.BoxDecoration(
        color: _grey50,
        border: pw.Border.all(color: _grey200, width: 0.5),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Teto individual por pessoa (${categorySummary.category.label})',
            style: pw.TextStyle(
              font: fonts.semiBold,
              fontSize: 8,
              color: _textSecondary,
            ),
          ),
          pw.SizedBox(height: 4),
          ...categorySummary.personBreakdowns.map((person) {
            final totalFmt = _currencyFormat.format(person.totalInCents / 100);
            final deductibleFmt = _currencyFormat.format(
              person.deductibleInCents / 100,
            );
            final capFmt = person.capInCents != null
                ? _currencyFormat.format(person.capInCents! / 100)
                : null;
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      person.displayLabel,
                      style: pw.TextStyle(
                        font: fonts.semiBold,
                        fontSize: 8,
                        color: _textPrimary,
                      ),
                    ),
                  ),
                  pw.Row(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Text(
                        'Gasto: $totalFmt',
                        style: pw.TextStyle(
                          font: fonts.regular,
                          fontSize: 7.5,
                          color: _textPrimary,
                        ),
                      ),
                      if (capFmt != null) ...[
                        pw.SizedBox(width: 8),
                        pw.Text(
                          'Teto individual: $capFmt',
                          style: pw.TextStyle(
                            font: fonts.regular,
                            fontSize: 7.5,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                      pw.SizedBox(width: 8),
                      pw.Text(
                        'Dedutível: $deductibleFmt',
                        style: pw.TextStyle(
                          font: fonts.semiBold,
                          fontSize: 7.5,
                          color: _green800,
                        ),
                      ),
                      if (person.surplusInCents != null) ...[
                        pw.SizedBox(width: 6),
                        _surplusBadge(person.surplusInCents!, fonts),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  pw.Widget _surplusBadge(int surplusInCents, _PdfFonts fonts) {
    final formatted = _currencyFormat.format(
      surplusInCents / 100,
    );
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 1.5,
      ),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#FFF3E0'),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Text(
        'Excedente: $formatted',
        style: pw.TextStyle(
          font: fonts.semiBold,
          fontSize: 7.5,
          color: _amber700,
        ),
      ),
    );
  }

  pw.Table _buildExpenseTable(
    List<Expense> expenses,
    _PdfFonts fonts,
    PdfColor accentColor,
    Set<String> expenseIdsWithReceipts, {
    _ExpenseTableColumn? extraColumn,
  }) {
    final widths = [
      const pw.FixedColumnWidth(62),
      if (extraColumn != null) pw.FixedColumnWidth(extraColumn.width),
      const pw.FlexColumnWidth(),
      const pw.FixedColumnWidth(76),
      const pw.FixedColumnWidth(44),
    ];
    return pw.Table(
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _grey200, width: 0.5),
        bottom: pw.BorderSide(color: _grey200, width: 0.5),
      ),
      columnWidths: {for (final (index, width) in widths.indexed) index: width},
      children: [
        _tableHeaderRow(fonts, accentColor, extraColumn?.title),
        for (final (index, expense) in expenses.indexed)
          _tableDataRow(
            expense,
            index,
            fonts,
            extraValue: extraColumn?.value(expense),
            hasReceipt: _hasReceipt(expense, expenseIdsWithReceipts),
          ),
      ],
    );
  }

  pw.TableRow _tableHeaderRow(
    _PdfFonts fonts,
    PdfColor accentColor,
    String? extraTitle,
  ) {
    pw.Widget cell(String text, {pw.Alignment? align}) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            font: fonts.semiBold,
            fontSize: 8,
            color: _textSecondary,
          ),
        ),
      );
    }

    return pw.TableRow(
      repeat: true,
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: accentColor, width: 1.5),
        ),
      ),
      children: [
        cell('DATA'),
        if (extraTitle != null) cell(extraTitle),
        cell('BENEFICIÁRIO / CNPJ'),
        cell('VALOR', align: pw.Alignment.centerRight),
        cell('COMP.', align: pw.Alignment.center),
      ],
    );
  }

  pw.TableRow _tableDataRow(
    Expense e,
    int index,
    _PdfFonts fonts, {
    required bool hasReceipt,
    String? extraValue,
  }) {
    final rowColor = index.isOdd ? _grey50 : PdfColors.white;
    final hasCnpj = e.cnpj != null && e.cnpj!.isNotEmpty;

    return pw.TableRow(
      decoration: pw.BoxDecoration(color: rowColor),
      children: [
        // Date
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: pw.Text(
            _dateFormat.format(e.date),
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 8.5,
              color: _textPrimary,
            ),
          ),
        ),
        if (extraValue != null)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: pw.Text(
              extraValue,
              style: pw.TextStyle(
                font: fonts.regular,
                fontSize: 8,
                color: _textPrimary,
              ),
            ),
          ),
        // Beneficiary + CNPJ
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                ExportFilenameHelper.expenseLabel(e),
                style: pw.TextStyle(
                  font: fonts.regular,
                  fontSize: 8.5,
                  color: _textPrimary,
                ),
              ),
              if (hasCnpj)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 1),
                  child: pw.Text(
                    _formatCnpj(e.cnpj!),
                    style: pw.TextStyle(
                      font: fonts.regular,
                      fontSize: 7,
                      color: _grey500,
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Amount (right-aligned)
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            _currencyFormat.format(e.amountInCents / 100),
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 8.5,
              color: _textPrimary,
            ),
          ),
        ),
        // Receipt indicator
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          alignment: pw.Alignment.center,
          child: pw.Container(
            width: 14,
            height: 14,
            decoration: pw.BoxDecoration(
              color: hasReceipt ? _green50 : PdfColor.fromHex('#FBE9E7'),
              shape: pw.BoxShape.circle,
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              hasReceipt ? 'S' : 'N',
              style: pw.TextStyle(
                font: fonts.bold,
                fontSize: 6.5,
                color: hasReceipt ? _green800 : PdfColor.fromHex('#D84315'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Grand total ──────────────────────────────────────────────────────────

  pw.Widget _buildDependentDeduction(AnnualSummary summary, _PdfFonts fonts) {
    final deduction = _currencyFormat.format(
      summary.dependentDeductionInCents / 100,
    );
    return pw.Text(
      'Dedução por dependentes (${summary.dependentCount}): $deduction',
      style: pw.TextStyle(font: fonts.semiBold, fontSize: 9.5),
    );
  }

  pw.Widget _buildTotalRow(String label, int cents, _PdfFonts fonts) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: pw.BoxDecoration(
        color: _green800,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              font: fonts.semiBold,
              fontSize: 13,
              color: PdfColors.white,
            ),
          ),
          pw.Text(
            _formatCurrency(cents),
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 15,
              color: PdfColors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared helpers ───────────────────────────────────────────────────────

  String _formatCnpj(String raw) {
    final d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.length != 14) return raw;
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}'
        '/${d.substring(8, 12)}-${d.substring(12)}';
  }
}
