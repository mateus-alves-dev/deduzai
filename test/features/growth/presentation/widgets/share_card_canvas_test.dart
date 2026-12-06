import 'package:deduzai/core/config/app_growth_config.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:deduzai/features/growth/presentation/widgets/share_card_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(ShareCardData data) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: FittedBox(
          child: ShareCardCanvas(data: data),
        ),
      ),
    ),
  );

  group('ShareCardCanvas', () {
    testWidgets('renders square 1:1 card in privacy mode without overflow', (
      tester,
    ) async {
      const data = ShareCardData(
        fiscalYear: 2026,
        readinessScore: 100,
        organizedReceiptsCount: 14,
        activeCategoriesCount: 4,
        estimatedSavingsInCents: 350000,
      );

      await tester.pumpWidget(wrap(data));

      expect(tester.takeException(), isNull);
      expect(find.text('DeduzAí'), findsOneWidget);
      expect(find.text('IR 2026'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Tudo pronto para o IR'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Comprovantes guardados'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Categorias dedutíveis'), findsOneWidget);
      expect(find.text('deduzai.app'), findsOneWidget);
      expect(find.textContaining(r'R$'), findsNothing);
      expect(find.text(AppGrowthConfig.estimateDisclaimer), findsNothing);
    });

    testWidgets('renders stories 9:16 card in privacy mode without overflow', (
      tester,
    ) async {
      const data = ShareCardData(
        fiscalYear: 2026,
        readinessScore: 86,
        organizedReceiptsCount: 1,
        activeCategoriesCount: 1,
        format: ShareCardFormat.stories,
      );

      await tester.pumpWidget(wrap(data));

      expect(tester.takeException(), isNull);
      expect(find.text('IR 2026'), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      expect(find.text('Pronto para o IR'), findsOneWidget);
      expect(find.text('Comprovante guardado'), findsOneWidget);
      expect(find.text('Categoria dedutível'), findsOneWidget);
      expect(find.textContaining(r'R$'), findsNothing);
    });

    for (final format in ShareCardFormat.values) {
      testWidgets(
        'renders estimated savings and disclaimer in ${format.name} format',
        (tester) async {
          final data = ShareCardData(
            fiscalYear: 2026,
            readinessScore: 95,
            organizedReceiptsCount: 22,
            activeCategoriesCount: 5,
            estimatedSavingsInCents: 1234567,
            showEstimatedSavings: true,
            format: format,
          );

          await tester.pumpWidget(wrap(data));

          expect(tester.takeException(), isNull);
          expect(find.text('Economia estimada no IR'), findsOneWidget);
          expect(find.textContaining('12.345,67'), findsOneWidget);
          expect(find.text(AppGrowthConfig.estimateDisclaimer), findsOneWidget);
        },
      );
    }

    testWidgets(
      'keeps savings hidden when showEstimatedSavings is true but amount <= 0',
      (tester) async {
        const data = ShareCardData(
          fiscalYear: 2026,
          readinessScore: 90,
          organizedReceiptsCount: 3,
          activeCategoriesCount: 2,
          estimatedSavingsInCents: 0,
          showEstimatedSavings: true,
        );

        await tester.pumpWidget(wrap(data));

        expect(tester.takeException(), isNull);
        expect(find.text('Economia estimada no IR'), findsNothing);
        expect(find.textContaining(r'R$'), findsNothing);
        expect(find.text(AppGrowthConfig.estimateDisclaimer), findsNothing);
      },
    );
  });
}
