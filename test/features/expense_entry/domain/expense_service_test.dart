import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = ExpenseService(db.expenseDao, db.receiptDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('PDF receipts', () {
    late Directory directory;
    late File pdf;
    const bytes = [37, 80, 68, 70, 45, 49, 46, 55];

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('expense_receipt_');
      addTearDown(() => directory.delete(recursive: true));
      pdf = await File('${directory.path}/receipt.pdf').writeAsBytes(bytes);
    });

    test(
      'createExpense persists the imported expense and its original',
      () async {
        await service.createExpense(
          date: DateTime(2025, 5, 10),
          category: DeductionCategory.saude,
          amountInCents: 25000,
          description: 'Consulta',
          origem: ExpenseOrigem.importado,
          imagePath: pdf.path,
          mimeType: 'application/pdf',
          ocrStatus: OcrStatus.partial,
        );

        final expense = (await db.expenseDao.getAll()).single;
        final receipt =
            (await db.receiptDao.watchByExpenseId(expense.id).first).single;
        expect(expense.origem, ExpenseOrigem.importado.value);
        expect(receipt.mimeType, 'application/pdf');
        expect(receipt.tamanhoBytes, bytes.length);
        expect(receipt.ocrStatus, OcrStatus.partial.name);
        expect(await File(receipt.localPath).readAsBytes(), bytes);
      },
    );

    test(
      'attachReceipt persists the PDF and keeps the existing origin',
      () async {
        await service.createExpense(
          date: DateTime(2025, 5, 10),
          category: DeductionCategory.saude,
          amountInCents: 25000,
          description: 'Consulta',
        );
        final expense = (await db.expenseDao.getAll()).single;
        await service.attachReceipt(
          expenseId: expense.id,
          imagePath: pdf.path,
          mimeType: 'application/pdf',
          ocrStatus: OcrStatus.failure,
        );

        final receipt =
            (await db.receiptDao.watchByExpenseId(expense.id).first).single;
        expect(receipt.mimeType, 'application/pdf');
        expect(receipt.tamanhoBytes, bytes.length);
        expect(receipt.ocrStatus, OcrStatus.failure.name);
        expect(
          (await db.expenseDao.getAll()).single.origem,
          ExpenseOrigem.manual.value,
        );
      },
    );

    test('a failed receipt insert leaves no partial expense', () async {
      await expectLater(
        service.createExpense(
          date: DateTime(2025, 5, 10),
          category: DeductionCategory.saude,
          amountInCents: 25000,
          description: 'Consulta',
          imagePath: '${directory.path}/missing.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await db.expenseDao.getAll(), isEmpty);
    });
  });

  group('ExpenseService dependent linking', () {
    test('createExpense defaults dependentId to null (Titular)', () async {
      await service.createExpense(
        date: DateTime(2025, 5, 10),
        category: DeductionCategory.saude,
        amountInCents: 25000,
        description: 'Consulta',
      );

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(1));
      expect(expenses.single.dependentId, isNull);
    });

    test('createExpense persists explicit dependentId', () async {
      await service.createExpense(
        date: DateTime(2025, 5, 10),
        category: DeductionCategory.educacao,
        amountInCents: 120000,
        description: 'Mensalidade escolar',
        dependentId: 'dep-1',
      );

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(1));
      expect(expenses.single.dependentId, 'dep-1');
    });

    test(
      'updateExpense reassigns attribution between Titular and dependents',
      () async {
        await service.createExpense(
          date: DateTime(2025, 5, 10),
          category: DeductionCategory.educacao,
          amountInCents: 80000,
          description: 'Escola',
        );

        final initial = (await db.expenseDao.getAll()).single;
        expect(initial.dependentId, isNull);

        // Titular -> dep-1
        await service.updateExpense(
          existing: initial,
          date: initial.date,
          category: DeductionCategory.educacao,
          amountInCents: initial.amountInCents,
          description: initial.description,
          dependentId: 'dep-1',
        );
        final linkedToDep1 = (await db.expenseDao.getAll()).single;
        expect(linkedToDep1.dependentId, 'dep-1');

        // dep-1 -> dep-2
        await service.updateExpense(
          existing: linkedToDep1,
          date: linkedToDep1.date,
          category: DeductionCategory.educacao,
          amountInCents: linkedToDep1.amountInCents,
          description: linkedToDep1.description,
          dependentId: 'dep-2',
        );
        final linkedToDep2 = (await db.expenseDao.getAll()).single;
        expect(linkedToDep2.dependentId, 'dep-2');

        // dep-2 -> Titular (null)
        await service.updateExpense(
          existing: linkedToDep2,
          date: linkedToDep2.date,
          category: DeductionCategory.educacao,
          amountInCents: linkedToDep2.amountInCents,
          description: linkedToDep2.description,
        );
        final cleared = (await db.expenseDao.getAll()).single;
        expect(cleared.dependentId, isNull);
      },
    );
  });
}
