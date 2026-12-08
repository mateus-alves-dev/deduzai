import 'dart:io';

import 'package:deduzai/core/database/app_database.dart' as db;
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/daos/receipt_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/accountant_sync/domain/sync_outbox_enqueuer.dart';
import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'expense_service.g.dart';

@riverpod
ExpenseService expenseService(Ref ref) => ExpenseService(
  ref.watch(expenseDaoProvider),
  ref.watch(receiptDaoProvider),
  syncEnqueuer: ref.watch(syncOutboxEnqueuerProvider),
);

class ExpenseService {
  ExpenseService(
    this._dao,
    this._receiptDao, {
    SyncOutboxEnqueuer? syncEnqueuer,
  }) : _syncEnqueuer = syncEnqueuer;

  final ExpenseDao _dao;
  final ReceiptDao _receiptDao;
  final SyncOutboxEnqueuer? _syncEnqueuer;
  static const _uuid = Uuid();

  Future<void> createExpense({
    required DateTime date,
    required DeductionCategory category,
    required int amountInCents,
    required String description,
    String? beneficiario,
    String? cnpj,
    String? dependentId,
    ExpenseOrigem origem = ExpenseOrigem.manual,
    String? imagePath,
    String mimeType = 'image/jpeg',
    OcrStatus? ocrStatus,
  }) async {
    final now = DateTime.now();
    final expenseId = _uuid.v4();

    await _dao.transaction(() async {
      await _dao.insertExpense(
        db.ExpensesCompanion.insert(
          id: expenseId,
          date: date,
          category: category.name,
          amountInCents: amountInCents,
          description: description,
          origem: Value(origem.value),
          beneficiario: Value(beneficiario),
          cnpj: Value(cnpj),
          dependentId: Value(dependentId),
          createdAt: now,
        ),
      );

      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final created = await _findExpenseById(expenseId);
        if (created != null) {
          await enqueuer.enqueueExpense(created, now: now);
        }
      }

      if (imagePath != null) {
        await attachReceipt(
          expenseId: expenseId,
          imagePath: imagePath,
          mimeType: mimeType,
          ocrStatus:
              ocrStatus ??
              (origem == ExpenseOrigem.ocr
                  ? OcrStatus.success
                  : OcrStatus.failure),
        );
      }
    });
  }

  Future<void> updateExpense({
    required db.Expense existing,
    required DateTime date,
    required DeductionCategory category,
    required int amountInCents,
    required String description,
    String? beneficiario,
    String? cnpj,
    String? dependentId,
  }) async {
    final now = DateTime.now();
    await _dao.transaction(() async {
      await _dao.updateExpense(
        db.ExpensesCompanion(
          id: Value(existing.id),
          date: Value(date),
          category: Value(category.name),
          amountInCents: Value(amountInCents),
          description: Value(description),
          beneficiario: Value(beneficiario),
          cnpj: Value(cnpj),
          dependentId: Value(dependentId),
          receiptPath: Value(existing.receiptPath),
          origem: Value(existing.origem),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(now),
          deletedAt: const Value(null),
        ),
      );
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final updated = await _findExpenseById(existing.id);
        if (updated != null) {
          await enqueuer.enqueueExpense(updated, now: now);
        }
      }
    });
  }

  Future<void> deleteExpense(String id) async {
    await _dao.transaction(() async {
      await _dao.softDelete(id);
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final deleted = await _findExpenseById(id);
        if (deleted != null) {
          await enqueuer.enqueueExpense(deleted);
        }
      }
    });
  }

  /// Attaches a new receipt to an existing expense (Spec 4.3).
  Future<void> attachReceipt({
    required String expenseId,
    required String imagePath,
    String mimeType = 'image/jpeg',
    OcrStatus? ocrStatus,
  }) async {
    final file = File(imagePath);
    final size = await file.length();
    final receiptId = _uuid.v4();
    final now = DateTime.now();

    await _receiptDao.attachedDatabase.transaction(() async {
      await _receiptDao.insertReceipt(
        db.ReceiptsCompanion.insert(
          id: receiptId,
          expenseId: expenseId,
          localPath: imagePath,
          mimeType: Value(mimeType),
          tamanhoBytes: Value(size),
          ocrStatus: Value(ocrStatus?.name),
          createdAt: now,
        ),
      );
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final inserted = await _receiptDao.findById(receiptId);
        if (inserted != null) {
          await enqueuer.enqueueReceipt(inserted, now: now);
        }
      }
    });
  }

  Future<db.Expense?> _findExpenseById(String id) {
    final database = _dao.attachedDatabase;
    return (database.select(database.expenses)
          ..where((e) => e.id.equals(id)))
        .getSingleOrNull();
  }
}
