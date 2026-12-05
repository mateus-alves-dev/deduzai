import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/features/settings/presentation/screens/terms_of_use_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'TermsOfUseScreen renders terms sections, Contato section, and updated '
    'revision date',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: TermsOfUseScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Termos de Uso'), findsOneWidget);
      expect(find.text('Aceitação dos termos'), findsOneWidget);
      expect(find.text('Isenção de responsabilidade'), findsOneWidget);

      final contatoFinder = find.text('Contato');
      await tester.scrollUntilVisible(
        contatoFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(contatoFinder, findsOneWidget);
      expect(
        find.textContaining(AppLegalConfig.supportEmail),
        findsOneWidget,
      );

      final updatedAtFinder = find.text(
        'Última atualização: ${AppLegalConfig.legalDocumentsUpdatedAt}',
      );
      await tester.scrollUntilVisible(
        updatedAtFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(updatedAtFinder, findsOneWidget);
    },
  );
}
