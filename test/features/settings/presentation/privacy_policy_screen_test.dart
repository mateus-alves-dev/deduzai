import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/features/settings/presentation/screens/privacy_policy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'PrivacyPolicyScreen discloses local data types, optional BrasilAPI CNPJ '
    'lookup, conditional Firebase southamerica-east1 sync, LGPD roles, '
    'deletion flows, Contato section, and updated revision date',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PrivacyPolicyScreen()),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;

      Future<void> scrollTo(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: scrollable,
        );
      }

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
      await scrollTo(brasilApiFinder);
      expect(brasilApiFinder, findsOneWidget);
      expect(
        find.textContaining('14 dígitos do CNPJ do prestador'),
        findsOneWidget,
      );
      expect(
        find.textContaining('O aplicativo funciona inteiramente offline'),
        findsNothing,
      );

      final cloudSyncHeadingFinder = find.textContaining(
        'Sincronização opcional com seu contador',
      );
      await scrollTo(cloudSyncHeadingFinder);
      expect(cloudSyncHeadingFinder, findsOneWidget);
      expect(
        find.textContaining('southamerica-east1'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('Concordar e conectar'), findsOneWidget);
      expect(
        find.textContaining('Iniciar sessão com a Apple'),
        findsOneWidget,
      );
      expect(
        find.textContaining('filtros salvos, preferências de CNPJ'),
        findsOneWidget,
      );

      final sensitiveHealthFinder = find.text(
        'Dados pessoais sensíveis de saúde',
      );
      await scrollTo(sensitiveHealthFinder);
      expect(sensitiveHealthFinder, findsOneWidget);
      expect(
        find.textContaining('Art. 5º, II e Art. 11 da Lei nº 13.709/2018'),
        findsOneWidget,
      );

      final rolesFinder = find.text('Papéis LGPD (Controlador e Operador)');
      await scrollTo(rolesFinder);
      expect(rolesFinder, findsOneWidget);
      expect(
        find.textContaining('Contador atua como Controlador'),
        findsOneWidget,
      );
      expect(
        find.textContaining('DeduzAí atua como Operador'),
        findsOneWidget,
      );

      final revocationHeadingFinder = find.text(
        'Revogação do consentimento e exclusão na nuvem',
      );
      await scrollTo(revocationHeadingFinder);
      expect(revocationHeadingFinder, findsOneWidget);
      expect(
        find.textContaining('Desconectar contador'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('Excluir conta na nuvem'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining(
          'escolha entre excluir também os dados e a conta na nuvem ou '
          'limpar apenas o armazenamento local',
        ),
        findsOneWidget,
      );

      final contatoFinder = find.text('Contato');
      await scrollTo(contatoFinder);
      expect(contatoFinder, findsOneWidget);
      expect(
        find.textContaining(AppLegalConfig.supportEmail),
        findsOneWidget,
      );
      expect(
        find.textContaining(AppLegalConfig.privacyPolicyUrl),
        findsOneWidget,
      );

      final updatedAtFinder = find.text(
        'Última atualização: ${AppLegalConfig.legalDocumentsUpdatedAt}',
      );
      await scrollTo(updatedAtFinder);
      expect(updatedAtFinder, findsOneWidget);
    },
  );
}
