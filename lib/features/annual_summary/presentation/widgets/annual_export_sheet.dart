import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/features/annual_summary/data/export_filename_helper.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/presentation/widgets/export_format_sheet.dart';
import 'package:flutter/material.dart';

typedef AnnualExportSelection = ({ExportFormat format, ExportOptions options});

class AnnualExportSheet extends StatefulWidget {
  const AnnualExportSheet({super.key});

  static Future<AnnualExportSelection?> show(BuildContext context) =>
      showModalBottomSheet<AnnualExportSelection>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const AnnualExportSheet(),
      );

  @override
  State<AnnualExportSheet> createState() => _AnnualExportSheetState();
}

class _AnnualExportSheetState extends State<AnnualExportSheet> {
  final _formKey = GlobalKey<FormState>();
  final _identification = ExpansibleController();
  final _name = TextEditingController();
  final _cpf = TextEditingController();
  final _cpfFocus = FocusNode();
  bool _includeReceiptAppendix = false;

  @override
  void dispose() {
    _identification.dispose();
    _name.dispose();
    _cpf.dispose();
    _cpfFocus.dispose();
    super.dispose();
  }

  void _select(ExportFormat format) {
    if (!_formKey.currentState!.validate()) {
      _identification.expand();
      _cpfFocus.requestFocus();
      return;
    }

    final name = _name.text.trim();
    final options = format == ExportFormat.csv
        ? const ExportOptions()
        : ExportOptions(
            includeReceiptAppendix: _includeReceiptAppendix,
            taxpayerName: name.isEmpty ? null : name,
            taxpayerCpf: ExportFilenameHelper.formatCpf(_cpf.text),
          );
    Navigator.of(context).pop((format: format, options: options));
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    0,
                    AppSpacing.sm,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    'Exportar resumo anual',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                SwitchListTile(
                  title: const Text('Incluir comprovantes no PDF'),
                  value: _includeReceiptAppendix,
                  onChanged: (value) =>
                      setState(() => _includeReceiptAppendix = value),
                ),
                ExpansionTile(
                  controller: _identification,
                  maintainState: true,
                  shape: const Border(),
                  title: const Text('Identificação do contribuinte (opcional)'),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      enableIMEPersonalizedLearning: false,
                      decoration: const InputDecoration(
                        labelText: 'Nome completo',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _cpf,
                      focusNode: _cpfFocus,
                      keyboardType: TextInputType.number,
                      enableIMEPersonalizedLearning: false,
                      decoration: const InputDecoration(labelText: 'CPF'),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        if (ExportFilenameHelper.formatCpf(value) != null) {
                          return null;
                        }
                        return 'Informe um CPF válido com 11 dígitos';
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Usado apenas neste arquivo. Não fica salvo no app.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                for (final format in ExportFormat.values)
                  ExportFormatTile(
                    format: format,
                    onTap: () => _select(format),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
