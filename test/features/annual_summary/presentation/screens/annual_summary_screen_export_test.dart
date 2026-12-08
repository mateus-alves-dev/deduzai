import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/dependents_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/annual_summary/data/dossier_export_models.dart';
import 'package:deduzai/features/annual_summary/data/dossier_export_service.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/screens/annual_summary_screen.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_button.dart';
import 'package:deduzai/features/dependents/presentation/providers/dependent_providers.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/monthly_summary/domain/monthly_summary_service.dart';
import 'package:deduzai/features/monthly_summary/presentation/providers/monthly_summary_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsDao extends Mock implements AppSettingsDao {}

class _MockDependentsDao extends Mock implements DependentsDao {}

class _PendingDossier extends DossierExportService {
  _PendingDossier() : super(const ExportService());

  final result = Completer<DossierResult>();
  int calls = 0;

  @override
  Future<DossierResult> generateDossier(
    AnnualSummary summary,
    List<Expense> expenses, {
    Map<String, Dependent> dependentsById = const {},
    ExportOptions options = const ExportOptions(),
  }) {
    calls++;
    return result.future;
  }
}

void main() {
  final now = DateTime.now();
  final year = now.year;
  final period = (year: year, month: now.month);
  final exportButton = find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == 'Exportar',
  );

  setUpAll(() => initializeDateFormatting('pt_BR'));

  Widget buildApp({bool empty = false, DossierExportService? dossier}) {
    final settings = _MockSettingsDao();
    when(() => settings.setValue(any(), any())).thenAnswer((_) async {});
    final dependents = _MockDependentsDao();
    when(dependents.getAllIncludingDeleted).thenAnswer((_) async => []);
    final summary = AnnualSummary(
      fiscalYear: year,
      categories: const [],
      totalInCents: 0,
      totalDeductibleInCents: empty ? 0 : 227508,
      dependentCount: empty ? 0 : 1,
      dependentDeductionInCents: empty ? 0 : 227508,
    );
    return ProviderScope(
      overrides: [
        annualSummaryProvider(year).overrideWith((_) => Stream.value(summary)),
        monthlySummaryProvider(period).overrideWith(
          (_) async => MonthlySummary(
            year: year,
            month: period.month,
            categories: const [],
            ytdCategories: const [],
            totalInCents: 0,
            prevMonthTotalInCents: 0,
          ),
        ),
        appSettingsDaoProvider.overrideWithValue(settings),
        dependentsDaoProvider.overrideWithValue(dependents),
        dependentListProvider.overrideWith((_) => Stream.value([])),
        grossAnnualIncomeProvider(year).overrideWith((_) async => null),
        taxReadinessAuditProvider(year).overrideWith(
          (_) => Stream.value(
            TaxReadinessReport(
              fiscalYear: year,
              score: 0,
              evaluatedExpenseCount: 0,
              isEmpty: true,
            ),
          ),
        ),
        annualCheckinOverviewProvider(year).overrideWith(
          (_) => Stream.value(
            AnnualCheckinOverview(
              fiscalYear: year,
              months: const [],
              upToDateCount: 0,
              eligibleMonthCount: 0,
            ),
          ),
        ),
        exportServiceProvider.overrideWithValue(const ExportService()),
        if (dossier != null)
          dossierExportServiceProvider.overrideWithValue(dossier),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const AnnualSummaryScreen(),
      ),
    );
  }

  Future<void> startDossier(WidgetTester tester) async {
    await tester.tap(exportButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dossiê completo IR (ZIP)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('hides exports for a year without expenses or dependents', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(empty: true));
    await tester.pumpAndSettle();
    expect(exportButton, findsNothing);
  });

  testWidgets('allows a dependents-only annual export and hides it on Mensal', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(exportButton, findsOneWidget);
    await tester.tap(find.text('Mensal'));
    await tester.pumpAndSettle();
    expect(exportButton, findsNothing);
    await tester.tap(find.text('Anual'));
    await tester.pumpAndSettle();
    expect(exportButton, findsOneWidget);
  });

  testWidgets(
    'guards a running export, shares the ZIP and warns about missing files',
    (tester) async {
      const share = MethodChannel('dev.fluttercommunity.plus/share');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(share, (call) async {
        calls.add(call);
        return 'synthetic-share-target';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(share, null));
      final dossier = _PendingDossier();

      await tester.pumpWidget(buildApp(dossier: dossier));
      await tester.pumpAndSettle();
      await startDossier(tester);
      expect(find.byType(ExportProgressIcon), findsOneWidget);
      expect(tester.widget<IconButton>(exportButton).onPressed, isNull);
      expect(dossier.calls, 1);

      dossier.result.complete(
        DossierResult(
          zipFile: File('/synthetic/dossier.zip'),
          receiptCount: 0,
          missingReceipts: const [
            MissingReceiptEntry(
              expenseId: 'e1',
              localPath: '/synthetic/missing',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(calls.single.method, 'share');
      expect(
        calls.single.arguments,
        containsPair('mimeTypes', ['application/zip']),
      );
      expect(
        calls.single.arguments,
        containsPair('paths', ['/synthetic/dossier.zip']),
      );
      expect(
        find.textContaining('1 comprovante não foi encontrado'),
        findsOneWidget,
      );
      expect(find.byType(ExportProgressIcon), findsNothing);
      expect(tester.widget<IconButton>(exportButton).onPressed, isNotNull);
    },
  );

  testWidgets('clears the loading indicator and shows a generation error', (
    tester,
  ) async {
    final dossier = _PendingDossier();
    await tester.pumpWidget(buildApp(dossier: dossier));
    await tester.pumpAndSettle();
    await startDossier(tester);
    expect(find.byType(ExportProgressIcon), findsOneWidget);

    dossier.result.completeError(StateError('synthetic failure'));
    await tester.pumpAndSettle();
    expect(find.text('Erro ao exportar. Tente novamente.'), findsOneWidget);
    expect(find.byType(ExportProgressIcon), findsNothing);
    expect(tester.widget<IconButton>(exportButton).onPressed, isNotNull);
  });
}
