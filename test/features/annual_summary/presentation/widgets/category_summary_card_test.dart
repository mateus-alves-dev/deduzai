import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/category_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  Widget buildCard(CategorySummary summary) {
    return MaterialApp(
      home: Scaffold(
        body: CategorySummaryCard(summary: summary),
      ),
    );
  }

  group('CategorySummaryCard — Previdência Privada (PGBL)', () {
    testWidgets(
      'without gross income (capInCents == null) shows 12% hint '
      'and INSS/RPPS prerequisite note',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.previdenciaPrivada,
          totalInCents: 1500000,
          deductibleInCents: 1500000,
          count: 2,
          expenses: [],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.text('Previdência Privada'), findsOneWidget);
        expect(
          find.text(
            'Informe sua renda bruta anual no simulador para calcular '
            'o teto de 12% do PGBL.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Dedução PGBL (até 12% da renda bruta tributável) exige '
            'contribuição à previdência oficial (INSS/RPPS).',
          ),
          findsOneWidget,
        );
        expect(find.byType(LinearProgressIndicator), findsNothing);
      },
    );

    testWidgets(
      'when capped and exceeded shows Teto, progress bar, surplus badge, '
      'and INSS/RPPS note without missing-income hint',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.previdenciaPrivada,
          totalInCents: 1500000,
          deductibleInCents: 1200000,
          capInCents: 1200000,
          surplusInCents: 300000,
          count: 3,
          expenses: [],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.textContaining('Teto:'), findsOneWidget);
        expect(find.textContaining('12.000,00'), findsWidgets);
        expect(
          find.textContaining('Teto atingido — excedente de'),
          findsOneWidget,
        );
        expect(find.textContaining('3.000,00'), findsOneWidget);
        expect(
          find.text(
            'Informe sua renda bruta anual no simulador para calcular '
            'o teto de 12% do PGBL.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Dedução PGBL (até 12% da renda bruta tributável) exige '
            'contribuição à previdência oficial (INSS/RPPS).',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'when capped and within limit shows Teto and INSS/RPPS note '
      'without surplus badge or missing-income hint',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.previdenciaPrivada,
          totalInCents: 1000000,
          deductibleInCents: 1000000,
          capInCents: 1200000,
          count: 1,
          expenses: [],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.textContaining('Teto:'), findsOneWidget);
        expect(find.textContaining('Teto atingido'), findsNothing);
        expect(
          find.text(
            'Informe sua renda bruta anual no simulador para calcular '
            'o teto de 12% do PGBL.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Dedução PGBL (até 12% da renda bruta tributável) exige '
            'contribuição à previdência oficial (INSS/RPPS).',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('non-PGBL category does not show PGBL hint or INSS/RPPS note', (
      tester,
    ) async {
      const summary = CategorySummary(
        category: DeductionCategory.saude,
        totalInCents: 500000,
        deductibleInCents: 500000,
        count: 2,
        expenses: [],
      );

      await tester.pumpWidget(buildCard(summary));

      expect(find.text('Saúde'), findsOneWidget);
      expect(find.textContaining('INSS/RPPS'), findsNothing);
      expect(find.textContaining('teto de 12% do PGBL'), findsNothing);
    });
  });

  group('CategorySummaryCard — Educação per-person breakdown', () {
    const eduCap = 356150;

    testWidgets(
      'single-person Titular Educação card uses standard cap bar and omits '
      'per-person breakdown',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.educacao,
          totalInCents: 400000,
          deductibleInCents: eduCap,
          capInCents: eduCap,
          surplusInCents: 400000 - eduCap,
          count: 2,
          expenses: [],
          personBreakdowns: [
            PersonCapSummary(
              dependentId: null,
              personName: 'Titular',
              totalInCents: 400000,
              deductibleInCents: eduCap,
              capInCents: eduCap,
              surplusInCents: 400000 - eduCap,
              count: 2,
            ),
          ],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.text('Educação'), findsOneWidget);
        expect(find.text('Detalhamento por pessoa'), findsNothing);
        expect(find.textContaining('Teto individual:'), findsNothing);
        expect(find.textContaining('Teto:'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(
          find.textContaining('Teto atingido — excedente de'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'multi-person Educação card renders per-person rows with removed label, '
      'individual cap, progress bars, and per-person surplus warning',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.educacao,
          totalInCents: 850000,
          deductibleInCents: eduCap + 100000 + 150000,
          capInCents: eduCap * 3,
          surplusInCents: 600000 - eduCap,
          count: 4,
          expenses: [],
          personBreakdowns: [
            PersonCapSummary(
              dependentId: null,
              personName: 'Titular',
              totalInCents: 600000,
              deductibleInCents: eduCap,
              capInCents: eduCap,
              surplusInCents: 600000 - eduCap,
              count: 2,
            ),
            PersonCapSummary(
              dependentId: 'dep-a',
              personName: 'Ana',
              totalInCents: 100000,
              deductibleInCents: 100000,
              capInCents: eduCap,
              count: 1,
            ),
            PersonCapSummary(
              dependentId: 'dep-old',
              personName: 'Pedro',
              totalInCents: 150000,
              deductibleInCents: 150000,
              capInCents: eduCap,
              count: 1,
              isDeleted: true,
            ),
          ],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.text('Detalhamento por pessoa'), findsOneWidget);
        expect(find.text('Titular'), findsOneWidget);
        expect(find.text('Ana'), findsOneWidget);
        expect(find.text('Pedro (removido)'), findsOneWidget);
        expect(find.textContaining('Teto individual:'), findsNWidgets(3));
        expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
        // Only Titular exceeded the individual cap -> 1 surplus warning.
        expect(find.textContaining('Excedente de'), findsOneWidget);
        expect(find.textContaining('2.438,50'), findsOneWidget);
      },
    );

    testWidgets(
      'single dependent-only Educação card renders per-person breakdown',
      (tester) async {
        const summary = CategorySummary(
          category: DeductionCategory.educacao,
          totalInCents: 200000,
          deductibleInCents: 200000,
          capInCents: eduCap,
          count: 1,
          expenses: [],
          personBreakdowns: [
            PersonCapSummary(
              dependentId: 'dep-a',
              personName: 'Lucas',
              totalInCents: 200000,
              deductibleInCents: 200000,
              capInCents: eduCap,
              count: 1,
            ),
          ],
        );

        await tester.pumpWidget(buildCard(summary));

        expect(find.text('Detalhamento por pessoa'), findsOneWidget);
        expect(find.text('Lucas'), findsOneWidget);
        expect(find.textContaining('Teto individual:'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.textContaining('Excedente de'), findsNothing);
      },
    );
  });
}
