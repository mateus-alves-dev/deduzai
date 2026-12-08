import 'dart:async';

import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:deduzai/core/theme/app_theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

final RegExp _inviteCodePattern = RegExp(r'^[A-Z0-9][A-Z0-9_-]{1,63}$');

String? _normalizeCandidate(String? candidate) {
  if (candidate == null) return null;
  final normalized = candidate.trim().toUpperCase();
  if (normalized.isEmpty) return null;
  if (_inviteCodePattern.hasMatch(normalized)) {
    return normalized;
  }
  return null;
}

/// Extracts and normalizes an accountant invite code from raw QR contents.
///
/// Supports plain codes (`DEDUZ-SILVA`), custom scheme URIs
/// (`deduzai://invite/DEDUZ-SILVA`), and HTTPS links
/// (`https://deduzai.app/invite/DEDUZ-SILVA?code=...`).
String? extractInviteCodeFromQr(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.hasScheme) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'deduzai' && scheme != 'http' && scheme != 'https') {
      return null;
    }

    final queryCode = _normalizeCandidate(
      uri.queryParameters['code'] ?? uri.queryParameters['codigo'],
    );
    if (queryCode != null) {
      return queryCode;
    }

    final segments = uri.pathSegments
        .where((segment) => segment.trim().isNotEmpty)
        .toList(growable: false);

    for (var i = 0; i < segments.length - 1; i++) {
      final marker = segments[i].toLowerCase();
      if (marker == 'invite' || marker == 'convite') {
        final extracted = _normalizeCandidate(segments[i + 1]);
        if (extracted != null) return extracted;
      }
    }

    final hostLower = uri.host.toLowerCase();
    if (scheme == 'deduzai') {
      if ((hostLower == 'invite' || hostLower == 'convite') &&
          segments.isNotEmpty) {
        return _normalizeCandidate(segments.last);
      }
      if (segments.isEmpty &&
          hostLower.isNotEmpty &&
          hostLower != 'invite' &&
          hostLower != 'convite') {
        return _normalizeCandidate(uri.host);
      }
      return null;
    }

    if (segments.isNotEmpty) {
      final candidate = _normalizeCandidate(segments.last);
      if (candidate != null &&
          candidate != 'INVITE' &&
          candidate != 'CONVITE' &&
          candidate.contains('-')) {
        return candidate;
      }
    }
    return null;
  }

  return _normalizeCandidate(trimmed);
}

/// Opens a modal bottom sheet to scan an accountant's invite QR code.
///
/// Returns the normalized invite code when detected, or `null` if cancelled
/// or when manual entry is chosen.
Future<String?> showInviteQrScannerSheet(BuildContext context) =>
    showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => const InviteQrScannerSheet(),
    );

/// Modal bottom sheet scanning QR codes for accountant invite codes, with a
/// graceful fallback when camera hardware or permissions are unavailable.
class InviteQrScannerSheet extends StatefulWidget {
  const InviteQrScannerSheet({super.key});

  @override
  State<InviteQrScannerSheet> createState() => _InviteQrScannerSheetState();
}

class _InviteQrScannerSheetState extends State<InviteQrScannerSheet> {
  late final MobileScannerController _controller;
  bool _handledDetection = false;
  bool _cameraUnavailable = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      autoStart: false,
      formats: const [BarcodeFormat.qrCode],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_startScanner());
      }
    });
  }

  Future<void> _startScanner() async {
    try {
      await _controller.start();
    } on Object {
      if (mounted) {
        setState(() => _cameraUnavailable = true);
      }
    }
  }

  @override
  void dispose() {
    unawaited(_controller.dispose().catchError((Object _) {}));
    super.dispose();
  }

  void _handleDetect(BarcodeCapture capture) {
    if (_handledDetection || !mounted) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue ?? barcode.displayValue;
      if (raw == null) continue;
      final code = extractInviteCodeFromQr(raw);
      if (code != null) {
        _handledDetection = true;
        Navigator.of(context).pop(code);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.deduzaiColors;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Escanear QR code',
              style: AppTextStyles.titleLarge.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Aponte a câmera para o QR code fornecido pelo seu contador.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tokens.ledgerBorder),
                ),
                child: _cameraUnavailable
                    ? const _CameraUnavailableView()
                    : MobileScanner(
                        controller: _controller,
                        onDetect: _handleDetect,
                        placeholderBuilder: (_) => Center(
                          child: Text(
                            'Iniciando câmera...',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        errorBuilder: (_, _) => const _CameraUnavailableView(),
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Digitar código manualmente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraUnavailableView extends StatelessWidget {
  const _CameraUnavailableView();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Câmera indisponível no momento.',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Você pode digitar o código de convite manualmente usando o '
              'botão abaixo.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
