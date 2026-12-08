import 'package:deduzai/core/config/app_legal_config.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/widgets/deduzai_app_bar.dart';
import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: const DeduzaiAppBar(title: 'Política de Privacidade'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _section(
            'Introdução',
            'O DeduzAí é um aplicativo para registro e '
                'acompanhamento de gastos dedutíveis no Imposto de Renda. '
                'Levamos a sua privacidade a sério e estamos comprometidos '
                'com a proteção dos seus dados pessoais, em conformidade '
                'com a Lei Geral de Proteção de Dados (LGPD — Lei nº '
                '13.709/2018).',
            outline,
          ),
          _section(
            'Dados armazenados localmente',
            'O aplicativo registra e armazena localmente no seu '
                'dispositivo as seguintes informações:\n'
                '• Despesas dedutíveis (descrição, valores, categorias, '
                'datas, beneficiário e CNPJ do prestador)\n'
                '• Comprovantes fiscais em imagem e PDF\n'
                '• Dependentes cadastrados (nome, parentesco e data de '
                'nascimento)\n'
                '• Despesas recorrentes e regras de repetição\n'
                '• Preferências do aplicativo (perfil tributário, filtros '
                'salvos, tema, notificações e bloqueio biométrico)\n'
                '• Arquivos de backup local gerados por você',
            outline,
          ),
          _section(
            'Armazenamento local e consulta opcional de CNPJ',
            'Por padrão, usuários sem vínculo com contador operam 100% '
                'offline no próprio dispositivo, sem conta de usuário e sem '
                'sincronização em nuvem. Todos os seus registros pessoais e '
                'comprovantes ficam armazenados localmente em um banco de '
                'dados SQLite e no armazenamento interno do aplicativo.\n\n'
                'No modo local, a única comunicação externa de rede '
                'realizada pelo aplicativo é uma consulta pública e opcional '
                'via HTTPS à BrasilAPI (brasilapi.com.br) para enriquecer e '
                'categorizar automaticamente despesas a partir do CNPJ do '
                'prestador. Nessa consulta, são enviados exclusivamente os '
                '14 dígitos do CNPJ do prestador — nenhuma identidade do '
                'usuário, CPF, valor, descrição, dependente ou arquivo de '
                'comprovante é transmitido. Caso você esteja sem conexão ou '
                'a consulta não seja utilizada, o cadastro continua '
                'funcionando normalmente.',
            outline,
          ),
          _section(
            'Sincronização opcional com seu contador '
            '(Firebase — São Paulo / southamerica-east1)',
            'A sincronização em nuvem é totalmente opcional e só é ativada '
                'quando você decide vincular sua área de trabalho a um '
                'contador por código de convite ou QR Code em '
                'Configurações > Meu Contador (ou durante o onboarding), '
                'realiza autenticação (Google, Iniciar sessão com a Apple no '
                'iOS ou e-mail) e aceita o consentimento expresso da LGPD '
                '("Concordar e conectar").\n\n'
                'Quando vinculada, a sincronização utiliza infraestrutura '
                'Firebase na região southamerica-east1 (São Paulo, Brasil) '
                'para compartilhar com o contador escolhido: despesas '
                'dedutíveis, comprovantes fiscais (imagens e PDFs), '
                'dependentes, check-ins mensais, perfil tributário e '
                'revisões enviadas pelo contador. Preferências locais como '
                'filtros salvos, preferências de CNPJ, bloqueio biométrico '
                'e lembretes permanecem exclusivamente no dispositivo.',
            outline,
          ),
          _section(
            'Dados pessoais sensíveis de saúde',
            'Comprovantes médicos, odontológicos, psicológicos, '
                'hospitalares, laboratoriais e de saúde enviados na '
                'sincronização com seu contador constituem dados pessoais '
                'sensíveis referentes à saúde, nos termos da LGPD '
                '(Art. 5º, II e Art. 11 da Lei nº 13.709/2018). O envio '
                'desses registros à nuvem ocorre somente após o seu '
                'consentimento expresso, específico e destacado antes da '
                'ativação do vínculo.',
            outline,
          ),
          _section(
            'Papéis LGPD (Controlador e Operador)',
            'Enquanto você utiliza o DeduzAí sem vínculo com contador, '
                'nenhum dado sai do aparelho e todo o controle permanece '
                'exclusivamente com você.\n\n'
                'Quando há vínculo ativo, o Contador atua como Controlador '
                'do dossiê fiscal compartilhado e das revisões realizadas, e '
                'o DeduzAí atua como Operador, fornecendo a infraestrutura '
                'técnica isolada em southamerica-east1 (São Paulo, Brasil) '
                'para viabilizar a sincronização autorizada por você.',
            outline,
          ),
          _section(
            'Compartilhamento de dados',
            'O DeduzAí não vende, aluga nem compartilha seus dados '
                'pessoais com terceiros para fins comerciais, e não utiliza '
                'SDKs de publicidade ou rastreamento comportamental.\n\n'
                'Além da consulta opcional de CNPJ de 14 dígitos à '
                'BrasilAPI descrita acima e das exportações manuais de '
                'relatórios ou backups locais realizadas por você, seus '
                'dados só deixam o dispositivo quando você vincula '
                'expressamente um contador em Meu Contador, sendo '
                'acessíveis apenas ao profissional ativo.',
            outline,
          ),
          _section(
            'Revogação do consentimento e exclusão na nuvem',
            'Você pode revogar o consentimento e interromper a '
                'sincronização a qualquer momento em Configurações > Meu '
                'Contador tocando em "Desconectar contador". O acesso do '
                'contador na nuvem é revogado imediatamente, mantendo 100% '
                'das suas despesas, comprovantes e dependentes salvos '
                'offline no aparelho.\n\n'
                'Para apagar definitivamente sua conta na nuvem e todos os '
                'registros e comprovantes sincronizados em '
                'southamerica-east1, utilize Configurações > Dados > '
                'Excluir conta na nuvem (ou a opção equivalente em Meu '
                'Contador), mediante confirmação em duas etapas e eventual '
                'reautenticação recente.\n\n'
                'Ao utilizar Configurações > Dados > Apagar todos os dados '
                'enquanto estiver vinculado a um contador, o aplicativo '
                'apresenta de forma clara a escolha entre excluir também os '
                'dados e a conta na nuvem ou limpar apenas o armazenamento '
                'local após desconectar e encerrar a sessão.',
            outline,
          ),
          _section(
            'Retenção e exclusão de dados',
            'Os comprovantes e registros de despesas são mantidos '
                'localmente enquanto permanecerem no aplicativo. '
                'Recomendamos guardar os comprovantes originais por no '
                'mínimo 5 anos, conforme exigência da Receita Federal para '
                'comprovação de deduções no Imposto de Renda.\n\n'
                'Você pode excluir todos os dados locais a qualquer momento '
                'em Configurações > Dados > Apagar todos os dados ou ao '
                'desinstalar o aplicativo, e pode excluir os dados da nuvem '
                'por meio de "Excluir conta na nuvem".',
            outline,
          ),
          _section(
            'Seus direitos (LGPD)',
            'Conforme a LGPD, você tem direito a:\n'
                '• Acessar todos os seus dados armazenados\n'
                '• Corrigir dados incompletos ou desatualizados\n'
                '• Revogar o consentimento a qualquer momento (Desconectar '
                'contador)\n'
                '• Excluir permanentemente seus dados locais e na nuvem '
                '(Excluir conta na nuvem e Apagar todos os dados)\n'
                '• Exportar seus dados em formato portátil (backup local e '
                'relatórios)\n\n'
                'Você exerce esses direitos diretamente pelo aplicativo — '
                'inclusive pelas opções "Desconectar contador", "Excluir '
                'conta na nuvem" e "Apagar todos os dados" nas '
                'Configurações — ou entrando em contato conosco pelo canal '
                'abaixo.',
            outline,
          ),
          _section(
            'Segurança',
            'A proteção dos seus dados conta com os mecanismos de '
                'segurança do seu dispositivo (senha, biometria e '
                'criptografia de disco) e com o bloqueio opcional do '
                'aplicativo configurável em Configurações > Segurança. Na '
                'sincronização opcional em nuvem, todo o tráfego ocorre sob '
                'criptografia em trânsito (HTTPS/TLS) e o armazenamento '
                'permanece isolado por usuário em southamerica-east1 (São '
                'Paulo, Brasil). Recomendamos manter o dispositivo protegido '
                'e realizar cópias de segurança periódicas.',
            outline,
          ),
          _section(
            'Alterações nesta política',
            'Esta política pode ser atualizada periodicamente. '
                'Alterações relevantes serão comunicadas por meio de '
                'atualizações do aplicativo e na página pública da Política '
                'de Privacidade.',
            outline,
          ),
          _section(
            'Contato',
            'Para dúvidas sobre esta Política de Privacidade, suporte '
                'ou solicitações relacionadas aos seus direitos sob a LGPD '
                '(encarregado / DPO), entre em contato pelo e-mail:\n'
                '${AppLegalConfig.supportEmail}\n\n'
                'Versão pública online:\n'
                '${AppLegalConfig.privacyPolicyUrl}',
            outline,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Última atualização: ${AppLegalConfig.legalDocumentsUpdatedAt}',
            style: AppTextStyles.labelMedium.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _section(String title, String body, Color subtitleColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            style: AppTextStyles.bodyMedium.copyWith(color: subtitleColor),
          ),
        ],
      ),
    );
  }
}
