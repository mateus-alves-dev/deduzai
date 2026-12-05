import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/expense_form_screen.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  late AppDatabase db;
  late File receipt;
  late OcrResult initial;

  setUp(() async {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await db.cnpjPreferenceDao.upsert('11222333000181', 'saude');
    final directory = await Directory.systemTemp.createTemp(
      'expense_form_pdf_',
    );
    addTearDown(() => directory.delete(recursive: true));
    receipt = await File(
      '${directory.path}/receipt.pdf',
    ).writeAsString('%PDF-1.7');
    initial = OcrResult(
      status: OcrStatus.success,
      imagePath: receipt.path,
      mimeType: 'application/pdf',
      originalFileName: 'nota.pdf',
      fromImport: true,
      valor: 18000,
      data: DateTime(2025, 3, 15),
      cnpj: '11222333000181',
      beneficiario: 'Clinica Exemplo',
    );
  });

  Future<GoRouter> openForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: '/new',
          builder: (_, state) =>
              ExpenseFormScreen(initialOcrResult: state.extra! as OcrResult),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    unawaited(router.push<void>('/new', extra: initial));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('prefills and persists an imported PDF with its data', (
    tester,
  ) async {
    await openForm(tester);
    for (final value in [
      '180,00',
      '15/03/2025',
      'Clinica Exemplo',
      '11.222.333/0001-81',
      'Categoria sugerida',
      'nota.pdf',
    ]) {
      expect(find.text(value), findsOneWidget);
    }

    await tester.runAsync(() async {
      await tester.tap(find.text('Salvar'));
      final expenses = await db.expenseDao
          .watchAll()
          .firstWhere(
            (rows) => rows.isNotEmpty,
          )
          .timeout(const Duration(seconds: 5));
      expect(expenses.single.origem, ExpenseOrigem.importado.value);
      expect(expenses.single.amountInCents, 18000);
      expect(expenses.single.cnpj, initial.cnpj);
      final stored = await db.receiptDao
          .watchByExpenseId(expenses.single.id)
          .first;
      expect(stored.single.mimeType, 'application/pdf');
      expect(stored.single.ocrStatus, OcrStatus.success.name);
      expect(stored.single.tamanhoBytes, receipt.lengthSync());
    });
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsNothing);
    expect(receipt.existsSync(), isTrue);
  });

  testWidgets('cancel deletes the copied receipt and inserts no rows', (
    tester,
  ) async {
    final router = await openForm(tester);
    await tester.runAsync(() async {
      final deleted = receipt.parent
          .watch(events: FileSystemEvent.delete)
          .firstWhere((event) => event.path == receipt.path);
      router.pop();
      await tester.pumpAndSettle();
      await deleted.timeout(const Duration(seconds: 5));
    });

    expect(receipt.existsSync(), isFalse);
    expect(await db.expenseDao.getAll(), isEmpty);
    expect(await db.select(db.receipts).get(), isEmpty);
  });
}
