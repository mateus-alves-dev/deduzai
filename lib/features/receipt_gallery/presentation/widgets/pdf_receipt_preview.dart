import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

class PdfReceiptPreview extends StatefulWidget {
  const PdfReceiptPreview({required this.path, super.key});

  final String path;

  @override
  State<PdfReceiptPreview> createState() => _PdfReceiptPreviewState();
}

class _PdfReceiptPreviewState extends State<PdfReceiptPreview> {
  final _controller = PdfViewerController();
  int _page = 1;
  int _pageCount = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        PdfViewer.file(
          widget.path,
          controller: _controller,
          params: PdfViewerParams(
            backgroundColor: colors.surfaceContainer,
            errorBannerBuilder: (_, _, _, _) => const Center(
              child: Text('Não foi possível carregar o PDF.'),
            ),
            onViewerReady: (document, controller) {
              if (!mounted) return;
              setState(() {
                _pageCount = document.pages.length;
                _page = controller.pageNumber ?? 1;
              });
            },
            onPageChanged: (page) {
              if (mounted && page != null && page != _page) {
                setState(() => _page = page);
              }
            },
          ),
        ),
        if (_pageCount > 0)
          Positioned(
            right: 12,
            bottom: 12,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text('$_page / $_pageCount'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
