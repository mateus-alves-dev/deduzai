import 'dart:io';

import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/annual_summary_provider.dart';
import 'package:deduzai/features/annual_summary/presentation/providers/gross_income_provider.dart';
import 'package:deduzai/features/growth/data/growth_share_service.dart';
import 'package:deduzai/features/growth/data/share_card_renderer.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/presentation/providers/growth_providers.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_card_canvas.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_summary_card_sheet.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockShareCardRenderer extends Mock implements ShareCardRenderer {}

class _MockGrowthShareService extends Mock implements GrowthShareService {}

void main() {
  const year = 2026;

  setUpAll(() {
    registerFallbackValue(GlobalKey());
    registerFallbackValue(ShareCardFormat.square);
    registerFallbackValue(File('/tmp/fallback.png'));
    registerFallbackValue(
      const ShareCardData(
        fiscalYear: year,
        readinessScore: 100,
        organizedReceiptsCount: 1,
        activeCategoriesCount: 1,
      ),
    );
    registerFallbackValue(Rect.zero);
  });

  AnnualSummary makeSummary() {
    final date = DateTime(year, 5, 12);
    final expense = Expense(
      id: 'e1',
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 600000,
      description: 'Cirurgia',
      origem: 'MANUAL',
      createdAt: date,
    );
    return AnnualSummary(
      fiscalYear: year,
      categories: [
        CategorySummary(
          category: DeductionCategory.saude,
          totalInCents: 600000,
          deductibleInCents: 600000,
          count: 1,
          expenses: [expense],
        ),
      ],
      totalInCents: 600000,
      totalDeductibleInCents: 600000,
    );
  }

  TaxReadinessReport makeReadiness() => const TaxReadinessReport(
    fiscalYear: year,
    score: 94,
    evaluatedExpenseCount: 4,
    isEmpty: false,
  );

  Widget buildSheet({
    int? grossIncomeInCents = 15000000,
    ShareCardRenderer? renderer,
    GrowthShareService? shareService,
  }) => ProviderScope(
    overrides: [
      annualSummaryProvider(year).overrideWith(
        (_) => Stream.value(makeSummary()),
      ),
      taxReadinessAuditProvider(year).overrideWith(
        (_) => Stream.value(makeReadiness()),
      ),
      grossAnnualIncomeProvider(year).overrideWith(
        (_) async => grossIncomeInCents,
      ),
      if (renderer != null)
        shareCardRendererProvider.overrideWithValue(renderer),
      if (shareService != null)
        growthShareServiceProvider.overrideWithValue(shareService),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: ShareSummaryCardSheet(fiscalYear: year),
      ),
    ),
  );

  group('ShareSummaryCardSheet', () {
    testWidgets('opens in privacy mode by default with square 1:1 layout', (
      tester,
    ) async {
      await tester.pumpWidget(buildSheet());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Compartilhar resumo do IR'), findsOneWidget);
      expect(find.text('94%'), findsOneWidget);
      expect(find.textContaining(r'R$'), findsNothing);

      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isFalse);
      expect(switchTile.onChanged, isNotNull);

      final canvas = tester.widget<ShareCardCanvas>(
        find.byType(ShareCardCanvas),
      );
      expect(canvas.data.format, ShareCardFormat.square);
      expect(canvas.data.isShowingEstimatedSavings, isFalse);
    });

    testWidgets('switches between Quadrado (1:1) and Stories (9:16)', (
      tester,
    ) async {
      await tester.pumpWidget(buildSheet());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stories (9:16)'));
      await tester.pumpAndSettle();

      var canvas = tester.widget<ShareCardCanvas>(find.byType(ShareCardCanvas));
      expect(canvas.data.format, ShareCardFormat.stories);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Quadrado (1:1)'));
      await tester.pumpAndSettle();

      canvas = tester.widget<ShareCardCanvas>(find.byType(ShareCardCanvas));
      expect(canvas.data.format, ShareCardFormat.square);
    });

    testWidgets('enables savings and disclaimer when opt-in switch is tapped', (
      tester,
    ) async {
      await tester.pumpWidget(buildSheet());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(find.textContaining(r'R$'), findsOneWidget);
      expect(find.text(AppGrowthConfig.estimateDisclaimer), findsOneWidget);

      final canvas = tester.widget<ShareCardCanvas>(
        find.byType(ShareCardCanvas),
      );
      expect(canvas.data.isShowingEstimatedSavings, isTrue);
    });

    testWidgets(
      'disables opt-in switch with explanation when gross income is missing',
      (tester) async {
        await tester.pumpWidget(buildSheet(grossIncomeInCents: null));
        await tester.pumpAndSettle();

        final switchTile = tester.widget<SwitchListTile>(
          find.byType(SwitchListTile),
        );
        expect(switchTile.value, isFalse);
        expect(switchTile.onChanged, isNull);
        expect(
          find.textContaining('Informe sua renda anual'),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders card and invokes share service on CTA tap', (
      tester,
    ) async {
      final mockRenderer = _MockShareCardRenderer();
      final mockShareService = _MockGrowthShareService();
      final renderedFile = File('/tmp/deduzai_share_ir_2026_stories.png');

      when(
        () => mockRenderer.renderBoundaryToPng(
          boundaryKey: any(named: 'boundaryKey'),
          fiscalYear: year,
          format: ShareCardFormat.stories,
        ),
      ).thenAnswer((_) async => renderedFile);

      when(
        () => mockShareService.shareCardImage(
          imageFile: renderedFile,
          data: any(named: 'data'),
          shareOrigin: any(named: 'shareOrigin'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildSheet(
          renderer: mockRenderer,
          shareService: mockShareService,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stories (9:16)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Compartilhar cartão'));
      await tester.pumpAndSettle();

      final captured = verify(
        () => mockShareService.shareCardImage(
          imageFile: renderedFile,
          data: captureAny(named: 'data'),
          shareOrigin: any(named: 'shareOrigin'),
        ),
      ).captured;
      final sharedData = captured.single as ShareCardData;
      expect(sharedData.fiscalYear, year);
      expect(sharedData.format, ShareCardFormat.stories);
      expect(sharedData.isShowingEstimatedSavings, isFalse);
    });

    testWidgets(
      'shows Portuguese SnackBar and re-enables CTA when sharing fails',
      (tester) async {
        final mockRenderer = _MockShareCardRenderer();
        final mockShareService = _MockGrowthShareService();

        when(
          () => mockRenderer.renderBoundaryToPng(
            boundaryKey: any(named: 'boundaryKey'),
            fiscalYear: any(named: 'fiscalYear'),
            format: any(named: 'format'),
          ),
        ).thenThrow(const ShareCardRenderException('render failed'));

        await tester.pumpWidget(
          buildSheet(
            renderer: mockRenderer,
            shareService: mockShareService,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Compartilhar cartão'));
        await tester.pumpAndSettle();

        expect(
          find.text('Não foi possível compartilhar o cartão. Tente novamente.'),
          findsOneWidget,
        );

        final ctaFinder = find.widgetWithText(
          FilledButton,
          'Compartilhar cartão',
        );
        expect(ctaFinder, findsOneWidget);
        expect(tester.widget<FilledButton>(ctaFinder).onPressed, isNotNull);
      },
    );
  });
}
