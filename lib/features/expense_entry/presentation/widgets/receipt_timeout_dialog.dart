import 'package:flutter/material.dart';

Future<bool> showReceiptTimeoutDialog(BuildContext context) async {
  final wait = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text('Processamento demorou mais que o esperado'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Aguardar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Preencher manualmente'),
        ),
      ],
    ),
  );
  return wait ?? false;
}
