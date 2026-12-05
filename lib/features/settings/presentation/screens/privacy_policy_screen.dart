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
            'Todos os seus registros pessoais e comprovantes são '
                'armazenados localmente no seu dispositivo, em um banco de '
                'dados SQLite e no armazenamento interno do aplicativo. O '
                'DeduzAí não possui conta de usuário nem servidores próprios '
                'para sincronização em nuvem.\n\n'
                'A única comunicação externa de rede realizada pelo '
                'aplicativo é uma consulta pública e opcional via HTTPS à '
                'BrasilAPI (brasilapi.com.br) para enriquecer e categorizar '
                'automaticamente despesas a partir do CNPJ do prestador. '
                'Nessa consulta, são enviados exclusivamente os 14 dígitos '
                'do CNPJ do prestador — nenhuma identidade do usuário, CPF, '
                'valor, descrição, dependente ou arquivo de comprovante é '
                'transmitido. Caso você esteja sem conexão ou a consulta '
                'não seja utilizada, o cadastro continua funcionando '
                'normalmente.',
            outline,
          ),
          _section(
            'Compartilhamento de dados',
            'O DeduzAí não vende, aluga nem compartilha seus dados '
                'pessoais com terceiros, e não utiliza SDKs de publicidade '
                'ou rastreamento comportamental.\n\n'
                'Além da consulta opcional de CNPJ de 14 dígitos à '
                'BrasilAPI descrita acima, seus dados só saem do dispositivo '
                'quando você opta expressamente por exportar ou compartilhar '
                'um relatório, dossiê ou arquivo de backup local.',
            outline,
          ),
          _section(
            'Retenção e exclusão de dados',
            'Os comprovantes e registros de despesas são mantidos '
                'localmente enquanto permanecerem no aplicativo. '
                'Recomendamos guardar os comprovantes originais por no '
                'mínimo 5 anos, conforme exigência da Receita Federal para '
                'comprovação de deduções no Imposto de Renda.\n\n'
                'Você pode excluir todos os dados armazenados a qualquer '
                'momento em Configurações > Dados > Apagar todos os dados, '
                'ou ao desinstalar o aplicativo.',
            outline,
          ),
          _section(
            'Seus direitos (LGPD)',
            'Conforme a LGPD, você tem direito a:\n'
                '• Acessar todos os seus dados armazenados\n'
                '• Corrigir dados incompletos ou desatualizados\n'
                '• Excluir permanentemente seus dados a qualquer momento\n'
                '• Exportar seus dados em formato portátil (backup local e '
                'relatórios)\n\n'
                'Como os dados permanecem armazenados localmente no seu '
                'dispositivo, você exerce esses direitos diretamente pelo '
                'aplicativo — inclusive pela opção "Apagar todos os dados" '
                'nas Configurações — ou entrando em contato conosco pelo '
                'canal abaixo.',
            outline,
          ),
          _section(
            'Segurança',
            'A proteção dos seus dados conta com os mecanismos de '
                'segurança do seu dispositivo (senha, biometria e '
                'criptografia de disco) e com o bloqueio opcional do '
                'aplicativo configurável em Configurações > Segurança. '
                'Recomendamos manter o dispositivo protegido e realizar '
                'cópias de segurança periódicas.',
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
