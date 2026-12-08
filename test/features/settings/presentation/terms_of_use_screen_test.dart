import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/features/settings/presentation/screens/terms_of_use_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'TermsOfUseScreen renders terms sections, accountant linking terms, '
    'Contato section, and updated revision date',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: TermsOfUseScreen()),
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

      expect(find.text('Termos de Uso'), findsOneWidget);
      expect(find.text('Aceitação dos termos'), findsOneWidget);

      final accountantTermsFinder = find.text(
        'Vínculo opcional com contador e revisões',
      );
      await scrollTo(accountantTermsFinder);
      expect(accountantTermsFinder, findsOneWidget);
      expect(find.textContaining('Aprovado'), findsOneWidget);
      expect(find.textContaining('Precisa de ajuste'), findsOneWidget);
      expect(find.textContaining('Aguardando revisão'), findsOneWidget);
      expect(find.textContaining('Reenviado para revisão'), findsOneWidget);
      expect(
        find.textContaining(
          'sem exibir preços, cobranças, links de pagamento externos',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Desconectar contador'), findsOneWidget);
      expect(find.textContaining('Excluir conta na nuvem'), findsOneWidget);

      final disclaimerFinder = find.text('Isenção de responsabilidade');
      await scrollTo(disclaimerFinder);
      expect(disclaimerFinder, findsOneWidget);

      final contatoFinder = find.text('Contato');
      await scrollTo(contatoFinder);
      expect(contatoFinder, findsOneWidget);
      expect(
        find.textContaining(AppLegalConfig.supportEmail),
        findsOneWidget,
      );
      expect(
        find.textContaining(AppLegalConfig.supportUrl),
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
