// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_manifest.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BackupManifest _$BackupManifestFromJson(Map<String, dynamic> json) =>
    _BackupManifest(
      formatVersion: (json['formatVersion'] as num).toInt(),
      appVersion: json['appVersion'] as String,
      schemaVersion: (json['schemaVersion'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      counts: BackupCounts.fromJson(json['counts'] as Map<String, dynamic>),
      database: BackupFileEntry.fromJson(
        json['database'] as Map<String, dynamic>,
      ),
      receipts: (json['receipts'] as List<dynamic>)
          .map((e) => BackupReceiptEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$BackupManifestToJson(_BackupManifest instance) =>
    <String, dynamic>{
      'formatVersion': instance.formatVersion,
      'appVersion': instance.appVersion,
      'schemaVersion': instance.schemaVersion,
      'createdAt': instance.createdAt.toIso8601String(),
      'counts': instance.counts.toJson(),
      'database': instance.database.toJson(),
      'receipts': instance.receipts.map((e) => e.toJson()).toList(),
    };

_BackupCounts _$BackupCountsFromJson(Map<String, dynamic> json) =>
    _BackupCounts(
      expenses: (json['expenses'] as num).toInt(),
      archivedExpenses: (json['archivedExpenses'] as num).toInt(),
      receipts: (json['receipts'] as num).toInt(),
      dependents: (json['dependents'] as num).toInt(),
      recurringExpenses: (json['recurringExpenses'] as num).toInt(),
    );

Map<String, dynamic> _$BackupCountsToJson(_BackupCounts instance) =>
    <String, dynamic>{
      'expenses': instance.expenses,
      'archivedExpenses': instance.archivedExpenses,
      'receipts': instance.receipts,
      'dependents': instance.dependents,
      'recurringExpenses': instance.recurringExpenses,
    };

_BackupFileEntry _$BackupFileEntryFromJson(Map<String, dynamic> json) =>
    _BackupFileEntry(
      entry: json['entry'] as String,
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      sha256: json['sha256'] as String,
    );

Map<String, dynamic> _$BackupFileEntryToJson(_BackupFileEntry instance) =>
    <String, dynamic>{
      'entry': instance.entry,
      'sizeBytes': instance.sizeBytes,
      'sha256': instance.sha256,
    };

_BackupReceiptEntry _$BackupReceiptEntryFromJson(Map<String, dynamic> json) =>
    _BackupReceiptEntry(
      receiptId: json['receiptId'] as String,
      entry: json['entry'] as String,
      fileName: json['fileName'] as String,
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      sha256: json['sha256'] as String,
    );

Map<String, dynamic> _$BackupReceiptEntryToJson(_BackupReceiptEntry instance) =>
    <String, dynamic>{
      'receiptId': instance.receiptId,
      'entry': instance.entry,
      'fileName': instance.fileName,
      'sizeBytes': instance.sizeBytes,
      'sha256': instance.sha256,
    };
