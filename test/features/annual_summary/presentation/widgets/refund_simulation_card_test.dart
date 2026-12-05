import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/domain/models/annual_summary.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/refund_simulation_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeAppSettingsDao extends Fake implements AppSettingsDao {
  _FakeAppSettingsDao([Map<String, String>? initial])
    : _storage = Map<String, String>.from(initial ?? {});

  final Map<String, String> _storage;

  @override
  Future<String?> getValue(String key) async => _storage[key];

  @override
  Future<void> setValue(String key, String value) async {
    _storage[key] = value;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  AnnualSummary makeSummary({
    int fiscalYear = 2025,
    int totalDeductibleInCents = 2000000,
    List<CategorySummary> categories = const [],
  }) {
    return AnnualSummary(
      fiscalYear: fiscalYear,
      categories: categories,
      totalInCents: totalDeductibleInCents,
      totalDeductibleInCents: totalDeductibleInCents,
    );
  }

  Widget wrap(Widget child, {required AppSettingsDao settingsDao}) {
    return ProviderScope(
      overrides: [
        appSettingsDaoProvider.overrideWithValue(settingsDao),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  group('RefundSimulationCard', () {
    testWidgets('shows prompt when no gross annual income is entered', (
      tester,
    ) async {
      final dao = _FakeAppSettingsDao();
      await tester.pumpWidget(
        wrap(RefundSimulationCard(summary: makeSummary()), settingsDao: dao),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Informe sua renda bruta anual'),
        findsOneWidget,
      );
      expect(find.text('Modelo Completo recomendado'), findsNothing);
      expect(find.text('Desconto Simplificado recomendado'), findsNothing);
      expect(find.text('Mesmo resultado nos dois modelos'), findsNothing);
    });

    testWidgets(
      'recommends Modelo Completo with BRL delta, side-by-side cards, '
      'and expandable details',
      (tester) async {
        final dao = _FakeAppSettingsDao({
          AppSettingsKeys.grossAnnualIncome(2025): '10000000', // R$ 100.000
        });

        await tester.pumpWidget(
          wrap(
            RefundSimulationCard(
              summary: makeSummary(), // R$ 20.000 deductible (> 16.754,34)
            ),
            settingsDao: dao,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Modelo Completo recomendado'), findsOneWidget);
        // Delta = 89256 centavos = R$ 892,56
        expect(find.textContaining('892,56'), findsOneWidget);
        expect(
          find.textContaining('a mais que o Simplificado'),
          findsOneWidget,
        );
        expect(find.text('Modelo Completo'), findsOneWidget);
        expect(find.text('Desconto Simplificado'), findsOneWidget);
        expect(find.text('Melhor'), findsOneWidget);

        // Expand "Ver detalhes"
        await tester.tap(find.text('Ver detalhes'));
        await tester.pumpAndSettle();

        expect(find.text('IR sem deduções'), findsOneWidget);
        expect(find.text('Base de cálculo (Completo)'), findsOneWidget);
        expect(find.text('Alíquota efetiva (Completo)'), findsOneWidget);
        expect(find.text('Teto do desconto simplificado'), findsOneWidget);
        expect(find.text('Base de cálculo (Simplificado)'), findsOneWidget);
        expect(find.text('Alíquota efetiva (Simplificado)'), findsOneWidget);
        expect(find.textContaining('16.754,34'), findsWidgets);
      },
    );

    testWidgets('recommends Desconto Simplificado when deductions are lower', (
      tester,
    ) async {
      final dao = _FakeAppSettingsDao({
        AppSettingsKeys.grossAnnualIncome(2025): '5000000', // R$ 50.000
      });

      await tester.pumpWidget(
        wrap(
          RefundSimulationCard(
            summary: makeSummary(
              totalDeductibleInCents: 500000, // R$ 5.000 (< 20% = R$ 10.000)
            ),
          ),
          settingsDao: dao,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Desconto Simplificado recomendado'), findsOneWidget);
      // Delta = 75000 centavos = R$ 750,00
      expect(find.textContaining('750,00'), findsOneWidget);
      expect(find.textContaining('a mais que o Completo'), findsOneWidget);
      expect(find.text('Melhor'), findsOneWidget);
    });

    testWidgets('shows neutral tie banner when both models yield equal tax', (
      tester,
    ) async {
      final dao = _FakeAppSettingsDao({
        AppSettingsKeys.grossAnnualIncome(2025): '2000000', // Exempt R$ 20.000
      });

      await tester.pumpWidget(
        wrap(
          RefundSimulationCard(
            summary: makeSummary(totalDeductibleInCents: 500000),
          ),
          settingsDao: dao,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mesmo resultado nos dois modelos'), findsOneWidget);
      expect(find.text('Melhor'), findsNothing);
      expect(find.textContaining('a mais que o'), findsNothing);
    });

    testWidgets(
      'applies live PGBL 12% cap immediately while typing before debounce',
      (tester) async {
        final dao = _FakeAppSettingsDao();
        // Uncapped summary (no persisted income yet):
        // PGBL = R$ 15.000 + Saúde = R$ 5.000 => totalDeductible = R$ 20.000.
        // Typing R$ 100.000 must cap PGBL to R$ 12.000 => live deductible
        // becomes R$ 17.000,00 immediately.
        final summary = makeSummary(
          categories: const [
            CategorySummary(
              category: DeductionCategory.previdenciaPrivada,
              totalInCents: 1500000,
              deductibleInCents: 1500000,
              count: 1,
              expenses: [],
            ),
            CategorySummary(
              category: DeductionCategory.saude,
              totalInCents: 500000,
              deductibleInCents: 500000,
              count: 1,
              expenses: [],
            ),
          ],
        );

        await tester.pumpWidget(
          wrap(RefundSimulationCard(summary: summary), settingsDao: dao),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField), '10000000');
        await tester.pump(); // Before 500ms debounce fires

        expect(find.textContaining('17.000,00'), findsOneWidget);
        expect(find.textContaining('20.000,00'), findsNothing);

        // Flush the 500ms debounce timer before test disposal.
        await tester.pump(const Duration(milliseconds: 600));
      },
    );

    testWidgets(
      'resets and reloads year-specific income when fiscalYear changes',
      (tester) async {
        final dao = _FakeAppSettingsDao({
          AppSettingsKeys.grossAnnualIncome(2025): '10000000', // R$ 100.000
          AppSettingsKeys.grossAnnualIncome(2024): '6000000', // R$ 60.000
        });

        var currentSummary = makeSummary();
        late StateSetter setParentState;

        await tester.pumpWidget(
          wrap(
            StatefulBuilder(
              builder: (context, setState) {
                setParentState = setState;
                return RefundSimulationCard(summary: currentSummary);
              },
            ),
            settingsDao: dao,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('100.000,00'), findsOneWidget);

        // Switch to 2024 -> should load 2024's R$ 60.000,00.
        setParentState(() {
          currentSummary = makeSummary(fiscalYear: 2024);
        });
        await tester.pumpAndSettle();

        expect(find.text('60.000,00'), findsOneWidget);
        expect(find.text('100.000,00'), findsNothing);

        // Switch to 2023 (no persisted income) -> field clears.
        setParentState(() {
          currentSummary = makeSummary(fiscalYear: 2023);
        });
        await tester.pumpAndSettle();

        final field = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(field.controller!.text, isEmpty);
        expect(
          find.textContaining('Informe sua renda bruta anual'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'clearing persisted income does not re-seed old value during debounce',
      (tester) async {
        final dao = _FakeAppSettingsDao({
          AppSettingsKeys.grossAnnualIncome(2025): '10000000',
        });

        await tester.pumpWidget(
          wrap(RefundSimulationCard(summary: makeSummary()), settingsDao: dao),
        );
        await tester.pumpAndSettle();
        expect(find.text('100.000,00'), findsOneWidget);

        // Clear the field.
        await tester.enterText(find.byType(TextFormField), '');
        await tester.pump(const Duration(milliseconds: 100));

        final field = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(field.controller!.text, isEmpty);

        // Let debounce persist the clear.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(field.controller!.text, isEmpty);
      },
    );

    testWidgets('displays provisional notice banner for fiscal year 2026', (
      tester,
    ) async {
      final dao = _FakeAppSettingsDao({
        AppSettingsKeys.grossAnnualIncome(2026): '10000000',
      });

      await tester.pumpWidget(
        wrap(
          RefundSimulationCard(summary: makeSummary(fiscalYear: 2026)),
          settingsDao: dao,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('provisórios'), findsOneWidget);
      expect(find.textContaining('2026'), findsOneWidget);
    });

    testWidgets(
      'displays fallback disclaimer for unconfigured future fiscal year 2028',
      (tester) async {
        final dao = _FakeAppSettingsDao({
          AppSettingsKeys.grossAnnualIncome(2028): '10000000',
        });

        await tester.pumpWidget(
          wrap(
            RefundSimulationCard(summary: makeSummary(fiscalYear: 2028)),
            settingsDao: dao,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('2028'), findsOneWidget);
        expect(find.textContaining('2026'), findsOneWidget);
        expect(find.textContaining('ainda não disponível'), findsOneWidget);
        expect(find.text('Modelo Completo recomendado'), findsOneWidget);
      },
    );
  });
}
