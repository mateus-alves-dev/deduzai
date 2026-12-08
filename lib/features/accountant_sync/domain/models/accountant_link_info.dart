import 'package:freezed_annotation/freezed_annotation.dart';

part 'accountant_link_info.freezed.dart';
part 'accountant_link_info.g.dart';

/// Persisted synchronization link status stored in `accountant_link_state`.
enum AccountantLinkStatus {
  @JsonValue('unlinked')
  unlinked('unlinked'),
  @JsonValue('linking')
  linking('linking'),
  @JsonValue('linked')
  linked('linked'),
  @JsonValue('auth_expired')
  authExpired('auth_expired');

  const AccountantLinkStatus(this.value);

  final String value;

  static AccountantLinkStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final status in values) {
      if (status.value == raw) return status;
    }
    return null;
  }

  static AccountantLinkStatus fromValue(String? raw) =>
      tryParse(raw) ?? AccountantLinkStatus.unlinked;
}

/// Domain snapshot of the taxpayer's active accountant link state.
@freezed
abstract class AccountantLinkInfo with _$AccountantLinkInfo {
  const factory AccountantLinkInfo({
    String? clientUid,
    String? activeAccountantId,
    String? accountantName,
    String? accountantCrc,
    String? inviteCode,
    String? consentVersion,
    DateTime? consentAcceptedAt,
    DateTime? linkedAt,
    DateTime? lastSyncedAt,
    @Default(AccountantLinkStatus.unlinked) AccountantLinkStatus status,
  }) = _AccountantLinkInfo;

  const AccountantLinkInfo._();

  factory AccountantLinkInfo.fromJson(Map<String, dynamic> json) =>
      _$AccountantLinkInfoFromJson(json);

  bool get isLinked =>
      status == AccountantLinkStatus.linked && activeAccountantId != null;

  bool get isAuthExpired => status == AccountantLinkStatus.authExpired;
}
