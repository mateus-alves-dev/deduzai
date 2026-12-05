import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/expense_entry/data/pdf_receipt_service.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/camera_capture_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockPdfService extends Mock implements PdfReceiptService {}

void main() {
  const picker = MethodChannel('miguelruivo.flutter.plugins.filepicker');
  const path = '/fixture/nota.pdf';
  const selected = [
    {'path': path, 'name': 'nota.pdf', 'size': 12},
  ];
  const pdf = OcrResult(
    status: OcrStatus.partial,
    imagePath: '/documents/receipt.pdf',
    mimeType: 'application/pdf',
    fromImport: true,
  );
  late _MockPdfService service;
  Object? pickerResult;
  OcrResult? attachment;

  setUp(() {
    service = _MockPdfService();
    pickerResult = selected;
    attachment = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(picker, (call) async {
            expect(call.method, 'custom');
            expect(
              (call.arguments as Map<Object?, Object?>)['allowedExtensions'],
              [
                'pdf',
              ],
            );
            return pickerResult;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
  });

  Future<void> openCapture(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async {
                attachment = await context.push<OcrResult>('/camera');
              },
              child: const Text('Abrir captura'),
            ),
          ),
        ),
        GoRoute(
          path: '/camera',
          builder: (_, _) => const CameraCaptureScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pdfReceiptServiceProvider.overrideWithValue(service)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('Abrir captura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar PDF'));
  }

  testWidgets('returns the PDF attachment selected with the native picker', (
    tester,
  ) async {
    when(
      () => service.importFile(
        path,
        originalFileName: 'nota.pdf',
        onTimeout: any(named: 'onTimeout'),
      ),
    ).thenAnswer((_) async => pdf);
    await openCapture(tester);
    await tester.pumpAndSettle();

    expect(attachment, pdf);
    expect(find.byType(CameraCaptureScreen), findsNothing);
  });

  testWidgets('picker cancellation stays on the capture screen', (
    tester,
  ) async {
    pickerResult = null;
    await openCapture(tester);
    await tester.pumpAndSettle();

    expect(attachment, isNull);
    expect(find.byType(CameraCaptureScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    verifyZeroInteractions(service);
  });

  for (final error in PdfImportError.values) {
    testWidgets('shows the localized validation message for ${error.name}', (
      tester,
    ) async {
      final exception = PdfImportException(error);
      when(
        () => service.importFile(
          path,
          originalFileName: 'nota.pdf',
          onTimeout: any(named: 'onTimeout'),
        ),
      ).thenThrow(exception);
      await openCapture(tester);
      await tester.pumpAndSettle();

      expect(attachment, isNull);
      expect(find.text(exception.message), findsOneWidget);
      expect(find.byType(CameraCaptureScreen), findsOneWidget);
    });
  }

  testWidgets('manual timeout option returns the attached PDF', (tester) async {
    when(
      () => service.importFile(
        path,
        originalFileName: 'nota.pdf',
        onTimeout: any(named: 'onTimeout'),
      ),
    ).thenAnswer((invocation) async {
      await Future<void>.delayed(const Duration(seconds: 15));
      final onTimeout =
          invocation.namedArguments[#onTimeout]! as Future<bool> Function();
      expect(await onTimeout(), isFalse);
      return pdf.copyWith(status: OcrStatus.failure);
    });
    await openCapture(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    expect(find.text('Aguardar'), findsOneWidget);
    await tester.tap(find.text('Preencher manualmente'));
    await tester.pumpAndSettle();

    expect(attachment?.isPdf, isTrue);
    expect(attachment?.status, OcrStatus.failure);
  });
}
