import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_button.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:deduzai/features/monthly_summary/presentation/providers/monthly_summary_providers.dart';
import 'package:deduzai/features/monthly_summary/presentation/screens/monthly_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _March extends SelectedMonthNotifier {
  @override
  MonthPeriod build() => (year: 2026, month: 3);
}

class _MonthExport extends ExportService {
  final result = Completer<File>();
  MonthlySummary? summary;
  List<Expense>? expenses;

  @override
  Future<File> generateMonthlyCsv(
    MonthlySummary summary,
    List<Expense> expenses,
  ) {
    this.summary = summary;
    this.expenses = expenses;
    return result.future;
  }
}

void main() {
  const period = (year: 2026, month: 3);
  final date = DateTime(2026, 3, 14);
  final marchExpense = Expense(
    id: 'march-expense',
    date: date,
    category: 'saude',
    amountInCents: 10000,
    description: 'Consulta sintética',
    origem: 'MANUAL',
    createdAt: date,
  );
  final exportButton = find.widgetWithText(OutlinedButton, 'Exportar Março');

  setUpAll(() => initializeDateFormatting('pt_BR'));

  Widget app({
    required List<Expense> expenses,
    ExportService service = const ExportService(),
  }) {
    final summary = const MonthlySummaryService(AnnualSummaryService())
        .computeMonthly(
          monthExpenses: expenses,
          prevMonthExpenses: [],
          yearToDateExpenses: expenses,
          year: period.year,
          month: period.month,
        );
    return ProviderScope(
      overrides: [
        selectedMonthProvider.overrideWith(_March.new),
        monthlySummaryProvider(period).overrideWith((_) async => summary),
        monthlyExpensesProvider(period).overrideWith((_) async => expenses),
        exportServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: MonthlySummaryScreen()),
      ),
    );
  }

  testWidgets('hides export when the selected month is empty', (tester) async {
    await tester.pumpWidget(app(expenses: []));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum gasto registrado neste mês.'), findsOneWidget);
    expect(exportButton, findsNothing);
  });

  testWidgets('offers both formats and shares only the selected period', (
    tester,
  ) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return 'synthetic-share-target';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final service = _MonthExport();
    await tester.pumpWidget(app(expenses: [marchExpense], service: service));
    await tester.pumpAndSettle();
    await tester.tap(exportButton);
    await tester.pumpAndSettle();
    expect(find.text('Planilha CSV'), findsOneWidget);
    expect(find.text('Relatório PDF'), findsOneWidget);
    await tester.tap(find.text('Planilha CSV'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(ExportProgressIcon), findsOneWidget);
    expect(tester.widget<OutlinedButton>(exportButton).onPressed, isNull);
    expect(service.summary?.month, period.month);
    expect(service.summary?.year, period.year);
    expect(service.expenses, [marchExpense]);

    service.result.complete(File('/synthetic/march.csv'));
    await tester.pumpAndSettle();
    expect(calls.single.arguments, containsPair('mimeTypes', ['text/csv']));
    expect(find.byType(ExportProgressIcon), findsNothing);
    expect(tester.widget<OutlinedButton>(exportButton).onPressed, isNotNull);
  });
}
