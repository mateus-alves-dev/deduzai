import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/annual_export_sheet.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_format_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsDao extends Mock implements AppSettingsDao {}

void main() {
  testWidgets('validates CPF inline and discards identification after export', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = _MockSettingsDao();
    AnnualExportSelection? selection;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appSettingsDaoProvider.overrideWithValue(settings)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selection = await AnnualExportSheet.show(context);
                },
                child: const Text('Abrir opções'),
              ),
            ),
          ),
        ),
      ),
    );
    final open = find.text('Abrir opções');
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.text('Dossiê completo IR (ZIP)'), findsOneWidget);
    expect(find.text('Relatório PDF'), findsOneWidget);
    expect(find.text('Planilha CSV'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );

    final identification = find.text(
      'Identificação do contribuinte (opcional)',
    );
    await tester.tap(identification);
    await tester.pumpAndSettle();
    expect(
      find.text('Usado apenas neste arquivo. Não fica salvo no app.'),
      findsOneWidget,
    );
    final name = find.widgetWithText(TextFormField, 'Nome completo');
    final cpf = find.widgetWithText(TextFormField, 'CPF');
    await tester.enterText(name, 'Maria Silva');
    await tester.enterText(cpf, '12345');
    final pdf = find.text('Relatório PDF');
    await tester.ensureVisible(pdf);
    await tester.tap(pdf);
    await tester.pumpAndSettle();
    expect(find.text('Informe um CPF válido com 11 dígitos'), findsOneWidget);
    expect(selection, isNull);
    expect(find.byType(AnnualExportSheet), findsOneWidget);

    await tester.ensureVisible(cpf);
    await tester.enterText(cpf, '12345678901');
    final appendixSwitch = find.byType(SwitchListTile);
    await tester.ensureVisible(appendixSwitch);
    await tester.tap(appendixSwitch);
    await tester.pumpAndSettle();
    await tester.ensureVisible(pdf);
    await tester.tap(pdf);
    await tester.pumpAndSettle();
    expect(selection!.format, ExportFormat.pdf);
    expect(selection!.options.includeReceiptAppendix, isTrue);
    expect(selection!.options.taxpayerName, 'Maria Silva');
    expect(selection!.options.taxpayerCpf, '123.456.789-01');

    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(appendixSwitch).value, isFalse);
    await tester.tap(identification);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(name).controller!.text, isEmpty);
    expect(tester.widget<TextFormField>(cpf).controller!.text, isEmpty);
    verifyZeroInteractions(settings);
  });
}
