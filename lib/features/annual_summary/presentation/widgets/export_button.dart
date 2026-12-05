import 'package:deduzai/features/annual_summary/presentation/providers/export_controller.dart';
import 'package:flutter/material.dart';

class ExportIconButton extends StatelessWidget {
  const ExportIconButton({
    required this.tooltip,
    required this.loading,
    required this.onPressed,
    super.key,
  });

  final String tooltip;
  final bool loading;
  final ValueChanged<Rect>? onPressed;

  @override
  Widget build(BuildContext context) {
    final callback = onPressed;
    return IconButton(
      tooltip: tooltip,
      icon: loading ? const ExportProgressIcon() : const Icon(Icons.ios_share),
      onPressed: loading || callback == null
          ? null
          : () => callback(exportShareOrigin(context)),
    );
  }
}

class ExportProgressIcon extends StatelessWidget {
  const ExportProgressIcon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: 'Exportando',
    ),
  );
}
