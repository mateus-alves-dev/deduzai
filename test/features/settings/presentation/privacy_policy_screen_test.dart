import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'PrivacyPolicyScreen discloses local data types, optional BrasilAPI CNPJ '
    'lookup, Contato section, and updated revision date',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PrivacyPolicyScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Política de Privacidade'), findsOneWidget);
      expect(find.text('Dados armazenados localmente'), findsOneWidget);
      expect(
        find.textContaining('Comprovantes fiscais em imagem e PDF'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Dependentes cadastrados'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Despesas recorrentes'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Arquivos de backup local'),
        findsOneWidget,
      );

      final brasilApiFinder = find.textContaining('brasilapi.com.br');
      await tester.scrollUntilVisible(
        brasilApiFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(brasilApiFinder, findsOneWidget);
      expect(
        find.textContaining('14 dígitos do CNPJ do prestador'),
        findsOneWidget,
      );
      expect(
        find.textContaining('O aplicativo funciona inteiramente offline'),
        findsNothing,
      );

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
