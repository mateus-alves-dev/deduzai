import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';

enum ExportFormat {
  dossier(
    'Dossiê completo IR (ZIP)',
    Icons.folder_zip_outlined,
    'application/zip',
  ),
  pdf('Relatório PDF', Icons.picture_as_pdf_outlined, 'application/pdf'),
  csv('Planilha CSV', Icons.table_chart_outlined, 'text/csv')
  ;

  const ExportFormat(this.label, this.icon, this.mimeType);

  final String label;
  final IconData icon;
  final String mimeType;
}

Future<ExportFormat?> showExportFormatSheet(
  BuildContext context, {
  required String title,
}) => showModalBottomSheet<ExportFormat>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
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
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final format in [ExportFormat.csv, ExportFormat.pdf])
            ExportFormatTile(
              format: format,
              onTap: () => Navigator.of(context).pop(format),
            ),
        ],
      ),
    ),
  ),
);

class ExportFormatTile extends StatelessWidget {
  const ExportFormatTile({
    required this.format,
    required this.onTap,
    super.key,
  });

  final ExportFormat format;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDossier = format == ExportFormat.dossier;
    return ListTile(
      leading: Icon(format.icon),
      title: Text(format.label),
      subtitle: isDossier
          ? const Text('PDF + CSV + comprovantes organizados por categoria')
          : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isDossier ? colors.primaryContainer : null,
      iconColor: isDossier ? colors.onPrimaryContainer : null,
      textColor: isDossier ? colors.onPrimaryContainer : null,
      onTap: onTap,
    );
  }
}
