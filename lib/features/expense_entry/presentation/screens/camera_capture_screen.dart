import 'dart:io';

import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/expense_entry/data/ocr_service.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:deduzai/features/expense_entry/presentation/widgets/receipt_timeout_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class CameraCaptureScreen extends ConsumerStatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  ConsumerState<CameraCaptureScreen> createState() =>
      _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends ConsumerState<CameraCaptureScreen> {
  bool _isProcessing = false;
  bool _handlingSelection = false;

  Future<void> _captureFromSource(ImageSource source) async {
    if (_handlingSelection) return;
    _handlingSelection = true;
    try {
      final picker = ImagePicker();
      final service = ref.read(ocrServiceProvider);
      while (mounted) {
        final picked = await picker.pickImage(source: source, imageQuality: 85);
        if (picked == null || !mounted) return;

        final saved = await service.saveImage(File(picked.path));
        var handedOff = false;
        try {
          final lowQuality = await service.isLowQuality(saved.path);
          if (!mounted) return;
          if (lowQuality && (await _showLowQualityDialog() ?? false)) continue;
          if (!mounted) return;

          setState(() => _isProcessing = true);
          final result = await service.processImage(
            saved.path,
            mimeType: saved.mimeType,
            originalFileName: picked.name,
            onTimeout: _shouldWaitForExtraction,
          );
          handedOff = _returnReceipt(result);
          return;
        } finally {
          if (!handedOff) await ReceiptStorageHelper.deleteCopy(saved.path);
        }
      }
    } on Exception {
      _showError('Não foi possível abrir esta imagem.');
    } finally {
      _endSelection();
    }
  }

  Future<void> _pickPdf() async {
    if (_handlingSelection) return;
    _handlingSelection = true;
    try {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (!mounted || selection == null) return;
      final file = selection.files.single;
      final path = file.path;
      if (path == null) throw const PdfImportException(PdfImportError.corrupt);
      final service = ref.read(pdfReceiptServiceProvider);

      setState(() => _isProcessing = true);
      final result = await service.importFile(
        path,
        originalFileName: file.name,
        onTimeout: _shouldWaitForExtraction,
      );
      if (!_returnReceipt(result)) {
        await ReceiptStorageHelper.deleteCopy(result.imagePath);
      }
    } on PdfImportException catch (error) {
      _showError(error.message);
    } on Exception {
      _showError(const PdfImportException(PdfImportError.corrupt).message);
    } finally {
      _endSelection();
    }
  }

  Future<bool> _shouldWaitForExtraction() async =>
      mounted && await showReceiptTimeoutDialog(context);

  bool _returnReceipt(OcrResult result) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    context.pop<OcrResult>(result);
    return true;
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _endSelection() {
    _handlingSelection = false;
    if (mounted && _isProcessing) {
      setState(() => _isProcessing = false);
    }
  }

  Future<bool?> _showLowQualityDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Foto pode estar com baixa qualidade'),
        content: const Text('Deseja tentar novamente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Usar assim mesmo'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Capturar Comprovante'),
      ),
      body: _isProcessing ? _buildProcessing() : _buildCapture(),
    );
  }

  Widget _buildProcessing() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 16),
          Text(
            'Lendo comprovante…',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildCapture() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            // Framing overlay guide
            Center(
              child: Container(
                width: 280,
                height: 300,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white54, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'Enquadre a nota fiscal',
                    style: TextStyle(color: Colors.white54),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                _CaptureButton(
                  icon: Icons.camera_alt,
                  label: 'Fotografar',
                  onTap: () => _captureFromSource(ImageSource.camera),
                ),
                _CaptureButton(
                  icon: Icons.photo_library_outlined,
                  label: 'Usar foto existente',
                  onTap: () => _captureFromSource(ImageSource.gallery),
                ),
                _CaptureButton(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'Importar PDF',
                  onTap: _pickPdf,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 40),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
