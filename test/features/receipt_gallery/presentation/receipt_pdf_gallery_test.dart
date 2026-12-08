import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:deduzai/features/receipt_gallery/presentation/providers/receipt_viewer_provider.dart';
import 'package:deduzai/features/receipt_gallery/presentation/screens/archived_receipts_screen.dart';
import 'package:deduzai/features/receipt_gallery/presentation/screens/receipt_viewer_screen.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../support/receipt_pdf_fixture.dart';

class _MockExpenseService extends Mock implements ExpenseService {}

void main() {
  configurePdfiumForTests();
  late Directory directory;
  late File pdf;
  late AppDatabase db;
  late Expense expense;

  setUp(() async {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await ExpenseService(db.expenseDao, db.receiptDao).createExpense(
      date: DateTime(2025, 3, 15),
      category: DeductionCategory.saude,
      amountInCents: 10000,
      description: 'Consulta de teste',
      dependentId: 'dependente-1',
    );
    expense = (await db.expenseDao.getAll()).single;
    directory = await Directory.systemTemp.createTemp('pdf_gallery_test_');
    addTearDown(() => directory.delete(recursive: true));
    pdf = await writeDigitalReceipt(directory);
  });

  Receipt model(String path, {String? mimeType = 'application/pdf'}) => Receipt(
    id: 'receipt',
    expenseId: expense.id,
    localPath: path,
    mimeType: mimeType,
    syncState: 'local_only',
    createdAt: expense.createdAt,
  );

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 50 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  Widget viewer(Receipt receipt) => ProviderScope(
    overrides: [
      receiptsByExpenseProvider(
        expense.id,
      ).overrideWith((_) => Stream.value([receipt])),
      receiptViewerExpenseProvider(
        expense.id,
      ).overrideWith((_) => Stream.value(expense)),
    ],
    child: MaterialApp(home: ReceiptViewerScreen(expenseId: expense.id)),
  );

  testWidgets('renders a two-page PDF and updates its page indicator', (
    tester,
  ) async {
    await tester.pumpWidget(viewer(model(pdf.path)));
    await waitFor(tester, find.text('1 / 2'));
    expect(find.byType(Image), findsNothing);
    expect(find.text('Consulta de teste'), findsOneWidget);
    final viewerWidget = tester.widget<PdfViewer>(find.byType(PdfViewer));
    unawaited(
      viewerWidget.controller!.goToPage(pageNumber: 2, duration: Duration.zero),
    );
    await waitFor(tester, find.text('2 / 2'));

    final controller = viewerWidget.controller!;
    final zoomBefore = controller.currentZoom;
    final center = tester.getCenter(find.byType(PdfViewer));
    final left = await tester.startGesture(
      center - const Offset(40, 0),
      pointer: 1,
    );
    final right = await tester.startGesture(
      center + const Offset(40, 0),
      pointer: 2,
    );
    await tester.pump();
    await left.moveTo(center - const Offset(120, 0));
    await right.moveTo(center + const Offset(120, 0));
    await tester.pump();
    await left.up();
    await right.up();
    await tester.pump();
    expect(controller.currentZoom, greaterThan(zoomBefore));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shows an inline error for a missing PDF', (tester) async {
    await tester.pumpWidget(viewer(model('${directory.path}/missing.pdf')));
    await waitFor(tester, find.text('Não foi possível carregar o PDF.'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('attaches the PDF before asking about an amount mismatch', (
    tester,
  ) async {
    final service = _MockExpenseService();
    when(
      () => service.attachReceipt(
        expenseId: expense.id,
        imagePath: pdf.path,
        mimeType: 'application/pdf',
        ocrStatus: OcrStatus.partial,
      ),
    ).thenAnswer((_) async {});
    when(
      () => service.updateExpense(
        existing: expense,
        date: expense.date,
        category: DeductionCategory.saude,
        amountInCents: 18000,
        description: expense.description,
        dependentId: expense.dependentId,
      ),
    ).thenAnswer((_) async {});
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ReceiptViewerScreen(expenseId: expense.id),
        ),
        GoRoute(
          path: '/camera',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(
                OcrResult(
                  status: OcrStatus.partial,
                  imagePath: pdf.path,
                  mimeType: 'application/pdf',
                  valor: 18000,
                ),
              ),
              child: const Text('Usar PDF'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          expenseServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Adicione uma foto ou PDF da nota fiscal.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Adicionar comprovante agora'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    verify(
      () => service.attachReceipt(
        expenseId: expense.id,
        imagePath: pdf.path,
        mimeType: 'application/pdf',
        ocrStatus: OcrStatus.partial,
      ),
    ).called(1);
    expect(find.text('Valor diferente'), findsOneWidget);
    expect(find.text('Manter atual'), findsOneWidget);
    await tester.tap(find.text('Atualizar valor'));
    await tester.pump();
    verify(
      () => service.updateExpense(
        existing: expense,
        date: expense.date,
        category: DeductionCategory.saude,
        amountInCents: 18000,
        description: expense.description,
        dependentId: expense.dependentId,
      ),
    ).called(1);
  });

  testWidgets(
    'archive shows badge for PDFs, including older rows without MIME',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            archivedReceiptsWithExpenseProvider.overrideWith(
              (_) => Stream.value([
                (receipt: model(pdf.path, mimeType: null), expense: expense),
              ]),
            ),
          ],
          child: const MaterialApp(home: ArchivedReceiptsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
