import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/outbox_item.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// Snapshot of active [OutboxSyncEngine.flush] progress.
@immutable
class OutboxSyncProgress {
  const OutboxSyncProgress({
    required this.isSyncing,
    required this.processedCount,
    required this.totalCount,
  });

  final bool isSyncing;
  final int processedCount;
  final int totalCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutboxSyncProgress &&
          runtimeType == other.runtimeType &&
          isSyncing == other.isSyncing &&
          processedCount == other.processedCount &&
          totalCount == other.totalCount;

  @override
  int get hashCode => Object.hash(isSyncing, processedCount, totalCount);

  @override
  String toString() =>
      'OutboxSyncProgress(isSyncing: $isSyncing, '
      'processedCount: $processedCount, totalCount: $totalCount)';
}

/// Summary returned after an [OutboxSyncEngine.flush] run finishes.
@immutable
class OutboxFlushResult {
  const OutboxFlushResult({
    required this.syncedCount,
    required this.failedCount,
    required this.authExpired,
  });

  final int syncedCount;
  final int failedCount;
  final bool authExpired;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutboxFlushResult &&
          runtimeType == other.runtimeType &&
          syncedCount == other.syncedCount &&
          failedCount == other.failedCount &&
          authExpired == other.authExpired;

  @override
  int get hashCode => Object.hash(syncedCount, failedCount, authExpired);

  @override
  String toString() =>
      'OutboxFlushResult(syncedCount: $syncedCount, '
      'failedCount: $failedCount, authExpired: $authExpired)';
}

enum _ItemOutcome { synced, failed, authExpired }

/// Flushes local-first [SyncOutbox] mutations to Firebase in bounded batches
/// strictly while an accountant link is active.
class OutboxSyncEngine {
  OutboxSyncEngine(
    this._db,
    this._cloudGateway, {
    ReceiptStorageHelper? storageHelper,
    DateTime Function()? clock,
  }) : _storageHelper = storageHelper ?? const ReceiptStorageHelper(),
       _clock = clock ?? DateTime.now;

  static const int maxImageBytes = 10 * 1024 * 1024;
  static const int maxPdfBytes = 20 * 1024 * 1024;
  static const int maxConcurrentUploads = 2;
  static const int maxRetryAttempts = 5;

  static const String _grossIncomePrefix = 'gross_annual_income_';
  static const String _taxProfileEntityId = 'tax_profile';
  static const String _oversizedReceiptMessage =
      'Arquivo excede o limite de envio na nuvem (10 MB para imagens, '
      '20 MB para PDFs).';

  static final RegExp _alphanumericExtension = RegExp(r'^[a-z0-9]+$');

  final AppDatabase _db;
  final SyncCloudGateway _cloudGateway;
  final ReceiptStorageHelper _storageHelper;
  final DateTime Function() _clock;

  final ValueNotifier<OutboxSyncProgress> _progress = ValueNotifier(
    const OutboxSyncProgress(
      isSyncing: false,
      processedCount: 0,
      totalCount: 0,
    ),
  );

  Future<OutboxFlushResult>? _inFlightFlush;
  bool _disposed = false;

  ValueNotifier<OutboxSyncProgress> get progressListenable => _progress;

  /// Computes bounded exponential backoff (`5s, 10s, 20s, 40s, ... <= 300s`).
  static Duration backoffForAttempt(int attempt) {
    final exponent = (attempt - 1).clamp(0, 10);
    final seconds = math.min(300, 5 * (1 << exponent));
    return Duration(seconds: seconds);
  }

  /// Serializes an [Expense] row into the Firestore `expenses` payload shape.
  static Map<String, dynamic> serializeExpense(Expense expense) => {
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

  /// Serializes a [Receipt] row into the outbox `receipt` payload shape.
  static Map<String, dynamic> serializeReceipt(Receipt receipt) => {
    'expenseId': receipt.expenseId,
    'localPath': receipt.localPath,
    'mimeType': receipt.mimeType,
    'sizeBytes': receipt.tamanhoBytes,
    'ocrStatus': receipt.ocrStatus,
    'createdAt': receipt.createdAt.toUtc().toIso8601String(),
  };

  /// Serializes a [Dependent] row into the Firestore `dependents` payload.
  static Map<String, dynamic> serializeDependent(Dependent dependent) => {
    'name': dependent.name,
    'relationship': dependent.relationship,
    'birthDate': dependent.birthDate.toUtc().toIso8601String(),
    'createdAt': dependent.createdAt.toUtc().toIso8601String(),
    'updatedAt': dependent.updatedAt?.toUtc().toIso8601String(),
    'deletedAt': dependent.deletedAt?.toUtc().toIso8601String(),
  };

  /// Serializes a [MonthlyCheckin] row into the Firestore check-in payload.
  static Map<String, dynamic> serializeMonthlyCheckin(MonthlyCheckin checkin) =>
      {
        'year': checkin.year,
        'month': checkin.month,
        'outcome': checkin.outcome,
        'completedAt': checkin.completedAt.toUtc().toIso8601String(),
        'updatedAt': checkin.updatedAt.toUtc().toIso8601String(),
      };

  /// Enqueues all existing synced fiscal entities (including soft-deleted
  /// expenses and dependents) while excluding device-local preferences.
  Future<void> enqueueInitialBackfill() async {
    if (!await _db.accountantLinkDao.isLinked()) {
      return;
    }

    await _db.transaction(() async {
      final now = _clock();

      final expenses = await _db.select(_db.expenses).get();
      for (final expense in expenses) {
        await _db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: expense.id,
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode(serializeExpense(expense)),
          now: now,
        );
      }

      final receipts = await _db.select(_db.receipts).get();
      for (final receipt in receipts) {
        await _db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: receipt.id,
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode(serializeReceipt(receipt)),
          now: now,
        );
      }

      final dependents = await _db.select(_db.dependents).get();
      for (final dependent in dependents) {
        await _db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.dependent.value,
          entityId: dependent.id,
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode(serializeDependent(dependent)),
          now: now,
        );
      }

      final checkins = await _db.select(_db.monthlyCheckins).get();
      for (final checkin in checkins) {
        final yearMonth =
            '${checkin.year}-${checkin.month.toString().padLeft(2, '0')}';
        await _db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.monthlyCheckin.value,
          entityId: yearMonth,
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode(serializeMonthlyCheckin(checkin)),
          now: now,
        );
      }

      // Only `gross_annual_income_*` settings are synced; theme, biometrics,
      // reminders, filter favorites, CNPJ preferences, and recurring templates
      // stay strictly local.
      final settings = await _db.select(_db.appSettings).get();
      final grossIncomeByYear = <String, int>{};
      for (final row in settings) {
        if (!row.key.startsWith(_grossIncomePrefix)) continue;
        final yearSuffix = row.key.substring(_grossIncomePrefix.length);
        if (int.tryParse(yearSuffix) == null) continue;
        final amount = int.tryParse(row.value.trim());
        if (amount != null) {
          grossIncomeByYear[yearSuffix] = amount;
        }
      }
      if (grossIncomeByYear.isNotEmpty) {
        await _db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.taxProfile.value,
          entityId: _taxProfileEntityId,
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({'grossIncomeByYear': grossIncomeByYear}),
          now: now,
        );
      }
    });
  }

  /// Processes ready outbox items in concurrent batches of
  /// [maxConcurrentUploads], coalescing overlapping calls into one run.
  Future<OutboxFlushResult> flush() {
    final existing = _inFlightFlush;
    if (existing != null) {
      return existing;
    }
    final future = _flushInternal();
    _inFlightFlush = future;
    return future.whenComplete(() {
      if (identical(_inFlightFlush, future)) {
        _inFlightFlush = null;
      }
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _progress.dispose();
  }

  Future<OutboxFlushResult> _flushInternal() async {
    final link = await _db.accountantLinkDao.getState();
    final clientUid = link?.clientUid;
    final accountantId = link?.activeAccountantId;
    if (link == null ||
        link.status != AccountantLinkStatusValues.linked ||
        clientUid == null ||
        clientUid.isEmpty ||
        accountantId == null ||
        accountantId.isEmpty) {
      return const OutboxFlushResult(
        syncedCount: 0,
        failedCount: 0,
        authExpired: false,
      );
    }

    await _db.syncOutboxDao.resetStuckInFlight(now: _clock());

    var totalCount = await _countReadyPending(_clock());
    if (totalCount == 0) {
      _emitProgress(
        const OutboxSyncProgress(
          isSyncing: false,
          processedCount: 0,
          totalCount: 0,
        ),
      );
      return const OutboxFlushResult(
        syncedCount: 0,
        failedCount: 0,
        authExpired: false,
      );
    }

    var processedCount = 0;
    var syncedCount = 0;
    var failedCount = 0;
    var authExpired = false;

    _emitProgress(
      OutboxSyncProgress(
        isSyncing: true,
        processedCount: 0,
        totalCount: totalCount,
      ),
    );

    try {
      while (true) {
        final batch = await _db.syncOutboxDao.claimNextBatch(
          limit: maxConcurrentUploads,
          now: _clock(),
        );
        if (batch.isEmpty) {
          break;
        }

        final outcomes = await Future.wait(
          batch.map((item) => _processItem(item, clientUid: clientUid)),
        );

        var batchHadAuthExpired = false;
        for (final outcome in outcomes) {
          switch (outcome) {
            case _ItemOutcome.synced:
              syncedCount++;
              processedCount++;
            case _ItemOutcome.failed:
              failedCount++;
              processedCount++;
            case _ItemOutcome.authExpired:
              batchHadAuthExpired = true;
          }
        }

        if (batchHadAuthExpired) {
          authExpired = true;
          await _db.accountantLinkDao.updateStatus(
            AccountantLinkStatusValues.authExpired,
          );
          break;
        }

        totalCount = math.max(totalCount, processedCount);
        _emitProgress(
          OutboxSyncProgress(
            isSyncing: true,
            processedCount: processedCount,
            totalCount: totalCount,
          ),
        );
      }

      if (syncedCount > 0 && !authExpired) {
        await _db.accountantLinkDao.updateLastSyncedAt(_clock());
      }
    } finally {
      _emitProgress(
        OutboxSyncProgress(
          isSyncing: false,
          processedCount: processedCount,
          totalCount: math.max(totalCount, processedCount),
        ),
      );
    }

    return OutboxFlushResult(
      syncedCount: syncedCount,
      failedCount: failedCount,
      authExpired: authExpired,
    );
  }

  Future<int> _countReadyPending(DateTime now) async {
    final countExpr = _db.syncOutbox.id.count();
    final query = _db.selectOnly(_db.syncOutbox)
      ..where(
        _db.syncOutbox.status.equals(SyncOutboxStatusValues.pending) &
            (_db.syncOutbox.nextRetryAt.isNull() |
                _db.syncOutbox.nextRetryAt.isSmallerOrEqualValue(now)),
      )
      ..addColumns([countExpr]);
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  Future<_ItemOutcome> _processItem(
    SyncOutboxRow item, {
    required String clientUid,
  }) async {
    try {
      final entityType = OutboxEntityType.tryParse(item.entityType);
      final operation = OutboxOperation.tryParse(item.operation);
      if (entityType == null || operation == null) {
        await _markPermanentFailure(
          id: item.id,
          error:
              'Unsupported outbox entry: '
              '${item.entityType}/${item.operation}',
        );
        return _ItemOutcome.failed;
      }

      final payload = _decodePayload(item.payloadJson);
      switch (entityType) {
        case OutboxEntityType.expense:
          if (operation != OutboxOperation.upsert) {
            throw UnsupportedError(
              'Unsupported expense operation: ${item.operation}',
            );
          }
          await _cloudGateway.upsertExpense(
            clientUid: clientUid,
            expenseId: item.entityId,
            data: payload,
          );
        case OutboxEntityType.receipt:
          if (operation != OutboxOperation.upsert) {
            throw UnsupportedError(
              'Unsupported receipt operation: ${item.operation}',
            );
          }
          final uploaded = await _processReceiptUpsert(
            item: item,
            clientUid: clientUid,
            payload: payload,
          );
          if (!uploaded) {
            return _ItemOutcome.failed;
          }
        case OutboxEntityType.dependent:
          if (operation != OutboxOperation.upsert) {
            throw UnsupportedError(
              'Unsupported dependent operation: ${item.operation}',
            );
          }
          await _cloudGateway.upsertDependent(
            clientUid: clientUid,
            dependentId: item.entityId,
            data: payload,
          );
        case OutboxEntityType.monthlyCheckin:
          if (operation == OutboxOperation.delete) {
            await _cloudGateway.deleteMonthlyCheckin(
              clientUid: clientUid,
              yearMonth: item.entityId,
            );
          } else {
            await _cloudGateway.upsertMonthlyCheckin(
              clientUid: clientUid,
              yearMonth: item.entityId,
              data: payload,
            );
          }
        case OutboxEntityType.taxProfile:
          if (operation != OutboxOperation.upsert) {
            throw UnsupportedError(
              'Unsupported tax_profile operation: ${item.operation}',
            );
          }
          await _cloudGateway.upsertTaxProfile(
            clientUid: clientUid,
            grossIncomeByYear: _parseGrossIncomeByYear(payload),
          );
      }

      await _db.syncOutboxDao.markCompleted(item.id);
      return _ItemOutcome.synced;
    } on SyncAuthExpiredException {
      await _resetItemPending(item.id);
      return _ItemOutcome.authExpired;
    } on OversizedReceiptException catch (error) {
      await _updateReceiptRow(
        receiptId: item.entityId,
        syncState: 'failed_oversized',
      );
      await _markPermanentFailure(id: item.id, error: error.userMessage);
      return _ItemOutcome.failed;
    } on FormatException catch (error) {
      await _markPermanentFailure(id: item.id, error: error.toString());
      return _ItemOutcome.failed;
    } on Object catch (error) {
      final now = _clock();
      final nextAttempt = item.attemptCount + 1;
      if (nextAttempt >= maxRetryAttempts) {
        await _markPermanentFailure(
          id: item.id,
          attemptCount: nextAttempt,
          error: error.toString(),
          now: now,
        );
      } else {
        final delay = backoffForAttempt(nextAttempt);
        await _db.syncOutboxDao.markRetry(
          id: item.id,
          attemptCount: nextAttempt,
          nextRetryAt: now.add(delay),
          error: error.toString(),
          now: now,
        );
      }
      return _ItemOutcome.failed;
    }
  }

  Future<bool> _processReceiptUpsert({
    required SyncOutboxRow item,
    required String clientUid,
    required Map<String, dynamic> payload,
  }) async {
    final receiptRow = await _db.receiptDao.findById(item.entityId);
    final rawPath = (payload['localPath'] as String?) ?? receiptRow?.localPath;
    final file = await _resolveReceiptFile(
      primaryPath: rawPath,
      fallbackPath: receiptRow?.localPath,
    );

    final mimeType = _resolveReceiptMimeType(
      payload: payload,
      receiptRow: receiptRow,
      filePath: file.path,
    );
    final maxBytes = mimeType == 'application/pdf'
        ? maxPdfBytes
        : maxImageBytes;
    final sizeBytes = await file.length();

    if (sizeBytes > maxBytes) {
      await _updateReceiptRow(
        receiptId: item.entityId,
        syncState: 'failed_oversized',
      );
      await _markPermanentFailure(
        id: item.id,
        error: _oversizedReceiptMessage,
      );
      return false;
    }

    final bytes = await file.readAsBytes();
    final computedSha = sha256.convert(bytes).toString();
    final ext = _resolveReceiptExtension(
      filePath: file.path,
      mimeType: mimeType,
    );
    final storagePath = 'users/$clientUid/receipts/${item.entityId}.$ext';

    final needsBinaryUpload =
        receiptRow == null ||
        receiptRow.sha256 != computedSha ||
        receiptRow.remoteStoragePath != storagePath ||
        receiptRow.syncState != 'synced';

    if (needsBinaryUpload) {
      await _cloudGateway.uploadReceiptFile(
        clientUid: clientUid,
        storagePath: storagePath,
        localPath: file.path,
        mimeType: mimeType,
      );
    }

    final createdAt =
        (payload['createdAt'] as String?) ??
        receiptRow?.createdAt.toUtc().toIso8601String() ??
        _clock().toUtc().toIso8601String();
    final metadata = <String, dynamic>{
      'expenseId':
          (payload['expenseId'] as String?) ?? receiptRow?.expenseId ?? '',
      'storagePath': storagePath,
      'mimeType': mimeType,
      'sizeBytes': sizeBytes,
      'sha256': computedSha,
      'ocrStatus': payload.containsKey('ocrStatus')
          ? payload['ocrStatus']
          : receiptRow?.ocrStatus,
      'createdAt': createdAt,
    };

    await _cloudGateway.upsertReceipt(
      clientUid: clientUid,
      receiptId: item.entityId,
      data: metadata,
    );

    await _updateReceiptRow(
      receiptId: item.entityId,
      sha256Digest: computedSha,
      remoteStoragePath: storagePath,
      syncState: 'synced',
    );
    return true;
  }

  Future<File> _resolveReceiptFile({
    required String? primaryPath,
    required String? fallbackPath,
  }) async {
    final candidates = <String>[
      if (primaryPath != null && primaryPath.trim().isNotEmpty)
        primaryPath.trim(),
      if (fallbackPath != null &&
          fallbackPath.trim().isNotEmpty &&
          fallbackPath.trim() != primaryPath?.trim())
        fallbackPath.trim(),
    ];

    for (final candidate in candidates) {
      final direct = File(candidate);
      if (direct.existsSync()) {
        return direct;
      }
      final basename = _storageHelper.extractBasename(candidate);
      if (basename.isEmpty) continue;
      try {
        final docsDir = await _storageHelper.getDocumentsDirectory();
        final portable = _storageHelper.receiptFile(docsDir.path, basename);
        if (portable.existsSync()) {
          return portable;
        }
      } on Object {
        // Documents directory provider can be unavailable in unit tests.
      }
    }

    throw FileSystemException(
      'Receipt file not found locally',
      primaryPath ?? fallbackPath ?? '',
    );
  }

  String _resolveReceiptMimeType({
    required Map<String, dynamic> payload,
    required Receipt? receiptRow,
    required String filePath,
  }) {
    final raw = (payload['mimeType'] as String?) ?? receiptRow?.mimeType;
    final normalized = raw?.split(';').first.trim().toLowerCase();
    if (normalized != null && normalized.isNotEmpty) {
      return normalized;
    }
    return p.extension(filePath).toLowerCase() == '.pdf'
        ? 'application/pdf'
        : 'image/jpeg';
  }

  String _resolveReceiptExtension({
    required String filePath,
    required String mimeType,
  }) {
    if (mimeType == 'application/pdf') {
      return 'pdf';
    }
    final extension = p.extension(filePath).toLowerCase();
    if (extension.length > 1) {
      final suffix = extension.substring(1);
      if (_alphanumericExtension.hasMatch(suffix)) {
        return suffix;
      }
    }
    if (mimeType == 'image/png') {
      return 'png';
    }
    return 'jpg';
  }

  Map<String, dynamic> _decodePayload(String payloadJson) {
    final decoded = jsonDecode(payloadJson);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw const FormatException('Outbox payload must be a JSON object.');
  }

  Map<String, int> _parseGrossIncomeByYear(Map<String, dynamic> payload) {
    final rawMap = payload['grossIncomeByYear'];
    final parsed = <String, int>{};
    if (rawMap is! Map) {
      return parsed;
    }
    for (final entry in rawMap.entries) {
      final key = entry.key.toString();
      final value = entry.value;
      if (value is int) {
        parsed[key] = value;
      } else if (value is num) {
        parsed[key] = value.toInt();
      } else if (value is String) {
        final asInt = int.tryParse(value.trim());
        if (asInt != null) {
          parsed[key] = asInt;
        }
      }
    }
    return parsed;
  }

  Future<void> _updateReceiptRow({
    required String receiptId,
    required String syncState,
    String? sha256Digest,
    String? remoteStoragePath,
  }) => (_db.update(_db.receipts)..where((r) => r.id.equals(receiptId))).write(
    ReceiptsCompanion(
      sha256: sha256Digest != null ? Value(sha256Digest) : const Value.absent(),
      remoteStoragePath: remoteStoragePath != null
          ? Value(remoteStoragePath)
          : const Value.absent(),
      syncState: Value(syncState),
    ),
  );

  Future<void> _resetItemPending(String id) =>
      (_db.update(_db.syncOutbox)..where((t) => t.id.equals(id))).write(
        SyncOutboxCompanion(
          status: const Value(SyncOutboxStatusValues.pending),
          updatedAt: Value(_clock()),
        ),
      );

  Future<void> _markPermanentFailure({
    required String id,
    required String error,
    int? attemptCount,
    DateTime? now,
  }) async {
    final timestamp = now ?? _clock();
    await _db.syncOutboxDao.markPermanentFailure(
      id: id,
      error: error,
      now: timestamp,
    );
    if (attemptCount != null) {
      await (_db.update(_db.syncOutbox)..where((t) => t.id.equals(id))).write(
        SyncOutboxCompanion(attemptCount: Value(attemptCount)),
      );
    }
  }

  void _emitProgress(OutboxSyncProgress progress) {
    if (_disposed) return;
    _progress.value = progress;
  }
}
