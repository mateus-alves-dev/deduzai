// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outbox_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OutboxItem _$OutboxItemFromJson(Map<String, dynamic> json) => _OutboxItem(
  id: json['id'] as String,
  entityType: $enumDecode(_$OutboxEntityTypeEnumMap, json['entityType']),
  entityId: json['entityId'] as String,
  operation: $enumDecode(_$OutboxOperationEnumMap, json['operation']),
  payloadJson: json['payloadJson'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  attemptCount: (json['attemptCount'] as num?)?.toInt() ?? 0,
  nextRetryAt: json['nextRetryAt'] == null
      ? null
      : DateTime.parse(json['nextRetryAt'] as String),
  lastError: json['lastError'] as String?,
  status:
      $enumDecodeNullable(_$OutboxStatusEnumMap, json['status']) ??
      OutboxStatus.pending,
);

Map<String, dynamic> _$OutboxItemToJson(_OutboxItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'entityType': _$OutboxEntityTypeEnumMap[instance.entityType]!,
      'entityId': instance.entityId,
      'operation': _$OutboxOperationEnumMap[instance.operation]!,
      'payloadJson': instance.payloadJson,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'attemptCount': instance.attemptCount,
      'nextRetryAt': instance.nextRetryAt?.toIso8601String(),
      'lastError': instance.lastError,
      'status': _$OutboxStatusEnumMap[instance.status]!,
    };

const _$OutboxEntityTypeEnumMap = {
  OutboxEntityType.expense: 'expense',
  OutboxEntityType.receipt: 'receipt',
  OutboxEntityType.dependent: 'dependent',
  OutboxEntityType.monthlyCheckin: 'monthly_checkin',
  OutboxEntityType.taxProfile: 'tax_profile',
};

const _$OutboxOperationEnumMap = {
  OutboxOperation.upsert: 'upsert',
  OutboxOperation.delete: 'delete',
};

const _$OutboxStatusEnumMap = {
  OutboxStatus.pending: 'pending',
  OutboxStatus.inFlight: 'in_flight',
  OutboxStatus.failedPermanent: 'failed_permanent',
};
