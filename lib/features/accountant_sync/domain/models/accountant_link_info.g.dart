// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accountant_link_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AccountantLinkInfo _$AccountantLinkInfoFromJson(Map<String, dynamic> json) =>
    _AccountantLinkInfo(
      clientUid: json['clientUid'] as String?,
      activeAccountantId: json['activeAccountantId'] as String?,
      accountantName: json['accountantName'] as String?,
      accountantCrc: json['accountantCrc'] as String?,
      inviteCode: json['inviteCode'] as String?,
      consentVersion: json['consentVersion'] as String?,
      consentAcceptedAt: json['consentAcceptedAt'] == null
          ? null
          : DateTime.parse(json['consentAcceptedAt'] as String),
      linkedAt: json['linkedAt'] == null
          ? null
          : DateTime.parse(json['linkedAt'] as String),
      lastSyncedAt: json['lastSyncedAt'] == null
          ? null
          : DateTime.parse(json['lastSyncedAt'] as String),
      status:
          $enumDecodeNullable(_$AccountantLinkStatusEnumMap, json['status']) ??
          AccountantLinkStatus.unlinked,
    );

Map<String, dynamic> _$AccountantLinkInfoToJson(_AccountantLinkInfo instance) =>
    <String, dynamic>{
      'clientUid': instance.clientUid,
      'activeAccountantId': instance.activeAccountantId,
      'accountantName': instance.accountantName,
      'accountantCrc': instance.accountantCrc,
      'inviteCode': instance.inviteCode,
      'consentVersion': instance.consentVersion,
      'consentAcceptedAt': instance.consentAcceptedAt?.toIso8601String(),
      'linkedAt': instance.linkedAt?.toIso8601String(),
      'lastSyncedAt': instance.lastSyncedAt?.toIso8601String(),
      'status': _$AccountantLinkStatusEnumMap[instance.status]!,
    };

const _$AccountantLinkStatusEnumMap = {
  AccountantLinkStatus.unlinked: 'unlinked',
  AccountantLinkStatus.linking: 'linking',
  AccountantLinkStatus.linked: 'linked',
  AccountantLinkStatus.authExpired: 'auth_expired',
};
