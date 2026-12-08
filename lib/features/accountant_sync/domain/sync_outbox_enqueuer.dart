import 'dart:convert';

import 'package:deduzai/core/database/app_database.dart' as db;
import 'package:deduzai/core/database/daos/accountant_link_dao.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/expense_review_dao.dart';
import 'package:deduzai/core/database/daos/sync_outbox_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/features/accountant_sync/domain/models/outbox_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final syncOutboxEnqueuerProvider = Provider<SyncOutboxEnqueuer>(
  (ref) => SyncOutboxEnqueuer(
    linkDao: ref.watch(accountantLinkDaoProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    reviewDao: ref.watch(expenseReviewDaoProvider),
  ),
);

/// Enqueues coalesced outbox mutations when an accountant link is active.
///
/// Unlinked organic writes return immediately without creating outbox rows.
class SyncOutboxEnqueuer {
  SyncOutboxEnqueuer({
    required AccountantLinkDao linkDao,
    required SyncOutboxDao outboxDao,
    required ExpenseReviewDao reviewDao,
  }) : _linkDao = linkDao,
       _outboxDao = outboxDao,
       _reviewDao = reviewDao;

  static const _grossIncomeKeyPrefix = 'gross_annual_income_';

  final AccountantLinkDao _linkDao;
  final SyncOutboxDao _outboxDao;
  final ExpenseReviewDao _reviewDao;

  Future<bool> _shouldEnqueue() async {
    final row = await _linkDao.getState();
    return row != null &&
        row.activeAccountantId != null &&
        (row.status == AccountantLinkStatusValues.linked ||
            row.status == AccountantLinkStatusValues.authExpired);
  }

  Future<void> enqueueExpense(db.Expense expense, {DateTime? now}) async {
    if (!await _shouldEnqueue()) return;

    final payload = <String, dynamic>{
      'date': expense.date.toUtc().toIso8601String(),
      'fiscalYear': expense.date.year,
      'category': expense.category,
      'amountInCents': expense.amountInCents,
      'description': expense.description,
      'beneficiario': expense.beneficiario,
      'cnpj': expense.cnpj,
      'dependentId': expense.dependentId,
      'origem': expense.origem,
      'createdAt': expense.createdAt.toUtc().toIso8601String(),
      'updatedAt': expense.updatedAt?.toUtc().toIso8601String(),
      'deletedAt': expense.deletedAt?.toUtc().toIso8601String(),
    };

    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.expense.value,
      entityId: expense.id,
      operation: OutboxOperation.upsert.value,
      payloadJson: jsonEncode(payload),
      now: now,
    );

    if (expense.deletedAt == null) {
      final existing = await _reviewDao.getByExpenseId(expense.id);
      if (existing != null &&
          existing.status == ExpenseReviewStatusValues.needsFix) {
        await _reviewDao.markLocalResubmitted(expense.id);
      }
    }
  }

  Future<void> enqueueReceipt(db.Receipt receipt, {DateTime? now}) async {
    if (!await _shouldEnqueue()) return;

    final payload = <String, dynamic>{
      'expenseId': receipt.expenseId,
      'localPath': receipt.localPath,
      'mimeType': receipt.mimeType,
      'tamanhoBytes': receipt.tamanhoBytes,
      'ocrStatus': receipt.ocrStatus,
      'createdAt': receipt.createdAt.toUtc().toIso8601String(),
    };

    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.receipt.value,
      entityId: receipt.id,
      operation: OutboxOperation.upsert.value,
      payloadJson: jsonEncode(payload),
      now: now,
    );
  }

  Future<void> enqueueDependent(
    db.Dependent dependent, {
    DateTime? now,
  }) async {
    if (!await _shouldEnqueue()) return;

    final payload = <String, dynamic>{
      'name': dependent.name,
      'relationship': dependent.relationship,
      'birthDate': dependent.birthDate.toUtc().toIso8601String(),
      'createdAt': dependent.createdAt.toUtc().toIso8601String(),
      'updatedAt': dependent.updatedAt?.toUtc().toIso8601String(),
      'deletedAt': dependent.deletedAt?.toUtc().toIso8601String(),
    };

    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.dependent.value,
      entityId: dependent.id,
      operation: OutboxOperation.upsert.value,
      payloadJson: jsonEncode(payload),
      now: now,
    );
  }

  Future<void> enqueueMonthlyCheckin(
    db.MonthlyCheckin checkin, {
    DateTime? now,
  }) async {
    if (!await _shouldEnqueue()) return;

    final yearMonth = _formatYearMonth(checkin.year, checkin.month);
    final payload = <String, dynamic>{
      'year': checkin.year,
      'month': checkin.month,
      'outcome': checkin.outcome,
      'completedAt': checkin.completedAt.toUtc().toIso8601String(),
      'updatedAt': checkin.updatedAt.toUtc().toIso8601String(),
    };

    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.monthlyCheckin.value,
      entityId: yearMonth,
      operation: OutboxOperation.upsert.value,
      payloadJson: jsonEncode(payload),
      now: now,
    );
  }

  Future<void> enqueueMonthlyCheckinDelete({
    required int year,
    required int month,
    DateTime? now,
  }) async {
    if (!await _shouldEnqueue()) return;

    final yearMonth = _formatYearMonth(year, month);
    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.monthlyCheckin.value,
      entityId: yearMonth,
      operation: OutboxOperation.delete.value,
      payloadJson: '{}',
      now: now,
    );
  }

  Future<void> enqueueTaxProfile(
    Map<String, int> grossIncomeByYear, {
    DateTime? now,
  }) async {
    if (!await _shouldEnqueue()) return;

    await _outboxDao.enqueueCoalesced(
      entityType: OutboxEntityType.taxProfile.value,
      entityId: OutboxEntityType.taxProfile.value,
      operation: OutboxOperation.upsert.value,
      payloadJson: jsonEncode({'grossIncomeByYear': grossIncomeByYear}),
      now: now,
    );
  }

  Future<void> enqueueTaxProfileFromDao(
    AppSettingsDao settingsDao, {
    DateTime? now,
  }) async {
    if (!await _shouldEnqueue()) return;

    final rows = await settingsDao.select(settingsDao.appSettings).get();
    final entries = <MapEntry<String, int>>[];
    for (final row in rows) {
      if (!row.key.startsWith(_grossIncomeKeyPrefix)) continue;
      final yearKey = row.key.substring(_grossIncomeKeyPrefix.length);
      if (int.tryParse(yearKey) == null) continue;
      final parsed = int.tryParse(row.value);
      if (parsed != null && parsed > 0) {
        entries.add(MapEntry(yearKey, parsed));
      }
    }
    entries.sort((a, b) => a.key.compareTo(b.key));
    final grossIncomeByYear = Map<String, int>.fromEntries(entries);

    await enqueueTaxProfile(grossIncomeByYear, now: now);
  }

  static String _formatYearMonth(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';
}
