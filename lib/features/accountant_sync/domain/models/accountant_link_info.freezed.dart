// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'accountant_link_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AccountantLinkInfo {

 String? get clientUid; String? get activeAccountantId; String? get accountantName; String? get accountantCrc; String? get inviteCode; String? get consentVersion; DateTime? get consentAcceptedAt; DateTime? get linkedAt; DateTime? get lastSyncedAt; AccountantLinkStatus get status;
/// Create a copy of AccountantLinkInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountantLinkInfoCopyWith<AccountantLinkInfo> get copyWith => _$AccountantLinkInfoCopyWithImpl<AccountantLinkInfo>(this as AccountantLinkInfo, _$identity);

  /// Serializes this AccountantLinkInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccountantLinkInfo&&(identical(other.clientUid, clientUid) || other.clientUid == clientUid)&&(identical(other.activeAccountantId, activeAccountantId) || other.activeAccountantId == activeAccountantId)&&(identical(other.accountantName, accountantName) || other.accountantName == accountantName)&&(identical(other.accountantCrc, accountantCrc) || other.accountantCrc == accountantCrc)&&(identical(other.inviteCode, inviteCode) || other.inviteCode == inviteCode)&&(identical(other.consentVersion, consentVersion) || other.consentVersion == consentVersion)&&(identical(other.consentAcceptedAt, consentAcceptedAt) || other.consentAcceptedAt == consentAcceptedAt)&&(identical(other.linkedAt, linkedAt) || other.linkedAt == linkedAt)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,clientUid,activeAccountantId,accountantName,accountantCrc,inviteCode,consentVersion,consentAcceptedAt,linkedAt,lastSyncedAt,status);

@override
String toString() {
  return 'AccountantLinkInfo(clientUid: $clientUid, activeAccountantId: $activeAccountantId, accountantName: $accountantName, accountantCrc: $accountantCrc, inviteCode: $inviteCode, consentVersion: $consentVersion, consentAcceptedAt: $consentAcceptedAt, linkedAt: $linkedAt, lastSyncedAt: $lastSyncedAt, status: $status)';
}


}

/// @nodoc
abstract mixin class $AccountantLinkInfoCopyWith<$Res>  {
  factory $AccountantLinkInfoCopyWith(AccountantLinkInfo value, $Res Function(AccountantLinkInfo) _then) = _$AccountantLinkInfoCopyWithImpl;
@useResult
$Res call({
 String? clientUid, String? activeAccountantId, String? accountantName, String? accountantCrc, String? inviteCode, String? consentVersion, DateTime? consentAcceptedAt, DateTime? linkedAt, DateTime? lastSyncedAt, AccountantLinkStatus status
});




}
/// @nodoc
class _$AccountantLinkInfoCopyWithImpl<$Res>
    implements $AccountantLinkInfoCopyWith<$Res> {
  _$AccountantLinkInfoCopyWithImpl(this._self, this._then);

  final AccountantLinkInfo _self;
  final $Res Function(AccountantLinkInfo) _then;

/// Create a copy of AccountantLinkInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clientUid = freezed,Object? activeAccountantId = freezed,Object? accountantName = freezed,Object? accountantCrc = freezed,Object? inviteCode = freezed,Object? consentVersion = freezed,Object? consentAcceptedAt = freezed,Object? linkedAt = freezed,Object? lastSyncedAt = freezed,Object? status = null,}) {
  return _then(_self.copyWith(
clientUid: freezed == clientUid ? _self.clientUid : clientUid // ignore: cast_nullable_to_non_nullable
as String?,activeAccountantId: freezed == activeAccountantId ? _self.activeAccountantId : activeAccountantId // ignore: cast_nullable_to_non_nullable
as String?,accountantName: freezed == accountantName ? _self.accountantName : accountantName // ignore: cast_nullable_to_non_nullable
as String?,accountantCrc: freezed == accountantCrc ? _self.accountantCrc : accountantCrc // ignore: cast_nullable_to_non_nullable
as String?,inviteCode: freezed == inviteCode ? _self.inviteCode : inviteCode // ignore: cast_nullable_to_non_nullable
as String?,consentVersion: freezed == consentVersion ? _self.consentVersion : consentVersion // ignore: cast_nullable_to_non_nullable
as String?,consentAcceptedAt: freezed == consentAcceptedAt ? _self.consentAcceptedAt : consentAcceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,linkedAt: freezed == linkedAt ? _self.linkedAt : linkedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountantLinkStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [AccountantLinkInfo].
extension AccountantLinkInfoPatterns on AccountantLinkInfo {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccountantLinkInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccountantLinkInfo() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccountantLinkInfo value)  $default,){
final _that = this;
switch (_that) {
case _AccountantLinkInfo():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccountantLinkInfo value)?  $default,){
final _that = this;
switch (_that) {
case _AccountantLinkInfo() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? clientUid,  String? activeAccountantId,  String? accountantName,  String? accountantCrc,  String? inviteCode,  String? consentVersion,  DateTime? consentAcceptedAt,  DateTime? linkedAt,  DateTime? lastSyncedAt,  AccountantLinkStatus status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccountantLinkInfo() when $default != null:
return $default(_that.clientUid,_that.activeAccountantId,_that.accountantName,_that.accountantCrc,_that.inviteCode,_that.consentVersion,_that.consentAcceptedAt,_that.linkedAt,_that.lastSyncedAt,_that.status);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? clientUid,  String? activeAccountantId,  String? accountantName,  String? accountantCrc,  String? inviteCode,  String? consentVersion,  DateTime? consentAcceptedAt,  DateTime? linkedAt,  DateTime? lastSyncedAt,  AccountantLinkStatus status)  $default,) {final _that = this;
switch (_that) {
case _AccountantLinkInfo():
return $default(_that.clientUid,_that.activeAccountantId,_that.accountantName,_that.accountantCrc,_that.inviteCode,_that.consentVersion,_that.consentAcceptedAt,_that.linkedAt,_that.lastSyncedAt,_that.status);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? clientUid,  String? activeAccountantId,  String? accountantName,  String? accountantCrc,  String? inviteCode,  String? consentVersion,  DateTime? consentAcceptedAt,  DateTime? linkedAt,  DateTime? lastSyncedAt,  AccountantLinkStatus status)?  $default,) {final _that = this;
switch (_that) {
case _AccountantLinkInfo() when $default != null:
return $default(_that.clientUid,_that.activeAccountantId,_that.accountantName,_that.accountantCrc,_that.inviteCode,_that.consentVersion,_that.consentAcceptedAt,_that.linkedAt,_that.lastSyncedAt,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AccountantLinkInfo extends AccountantLinkInfo {
  const _AccountantLinkInfo({this.clientUid, this.activeAccountantId, this.accountantName, this.accountantCrc, this.inviteCode, this.consentVersion, this.consentAcceptedAt, this.linkedAt, this.lastSyncedAt, this.status = AccountantLinkStatus.unlinked}): super._();
  factory _AccountantLinkInfo.fromJson(Map<String, dynamic> json) => _$AccountantLinkInfoFromJson(json);

@override final  String? clientUid;
@override final  String? activeAccountantId;
@override final  String? accountantName;
@override final  String? accountantCrc;
@override final  String? inviteCode;
@override final  String? consentVersion;
@override final  DateTime? consentAcceptedAt;
@override final  DateTime? linkedAt;
@override final  DateTime? lastSyncedAt;
@override@JsonKey() final  AccountantLinkStatus status;

/// Create a copy of AccountantLinkInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountantLinkInfoCopyWith<_AccountantLinkInfo> get copyWith => __$AccountantLinkInfoCopyWithImpl<_AccountantLinkInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountantLinkInfoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccountantLinkInfo&&(identical(other.clientUid, clientUid) || other.clientUid == clientUid)&&(identical(other.activeAccountantId, activeAccountantId) || other.activeAccountantId == activeAccountantId)&&(identical(other.accountantName, accountantName) || other.accountantName == accountantName)&&(identical(other.accountantCrc, accountantCrc) || other.accountantCrc == accountantCrc)&&(identical(other.inviteCode, inviteCode) || other.inviteCode == inviteCode)&&(identical(other.consentVersion, consentVersion) || other.consentVersion == consentVersion)&&(identical(other.consentAcceptedAt, consentAcceptedAt) || other.consentAcceptedAt == consentAcceptedAt)&&(identical(other.linkedAt, linkedAt) || other.linkedAt == linkedAt)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,clientUid,activeAccountantId,accountantName,accountantCrc,inviteCode,consentVersion,consentAcceptedAt,linkedAt,lastSyncedAt,status);

@override
String toString() {
  return 'AccountantLinkInfo(clientUid: $clientUid, activeAccountantId: $activeAccountantId, accountantName: $accountantName, accountantCrc: $accountantCrc, inviteCode: $inviteCode, consentVersion: $consentVersion, consentAcceptedAt: $consentAcceptedAt, linkedAt: $linkedAt, lastSyncedAt: $lastSyncedAt, status: $status)';
}


}

/// @nodoc
abstract mixin class _$AccountantLinkInfoCopyWith<$Res> implements $AccountantLinkInfoCopyWith<$Res> {
  factory _$AccountantLinkInfoCopyWith(_AccountantLinkInfo value, $Res Function(_AccountantLinkInfo) _then) = __$AccountantLinkInfoCopyWithImpl;
@override @useResult
$Res call({
 String? clientUid, String? activeAccountantId, String? accountantName, String? accountantCrc, String? inviteCode, String? consentVersion, DateTime? consentAcceptedAt, DateTime? linkedAt, DateTime? lastSyncedAt, AccountantLinkStatus status
});




}
/// @nodoc
class __$AccountantLinkInfoCopyWithImpl<$Res>
    implements _$AccountantLinkInfoCopyWith<$Res> {
  __$AccountantLinkInfoCopyWithImpl(this._self, this._then);

  final _AccountantLinkInfo _self;
  final $Res Function(_AccountantLinkInfo) _then;

/// Create a copy of AccountantLinkInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clientUid = freezed,Object? activeAccountantId = freezed,Object? accountantName = freezed,Object? accountantCrc = freezed,Object? inviteCode = freezed,Object? consentVersion = freezed,Object? consentAcceptedAt = freezed,Object? linkedAt = freezed,Object? lastSyncedAt = freezed,Object? status = null,}) {
  return _then(_AccountantLinkInfo(
clientUid: freezed == clientUid ? _self.clientUid : clientUid // ignore: cast_nullable_to_non_nullable
as String?,activeAccountantId: freezed == activeAccountantId ? _self.activeAccountantId : activeAccountantId // ignore: cast_nullable_to_non_nullable
as String?,accountantName: freezed == accountantName ? _self.accountantName : accountantName // ignore: cast_nullable_to_non_nullable
as String?,accountantCrc: freezed == accountantCrc ? _self.accountantCrc : accountantCrc // ignore: cast_nullable_to_non_nullable
as String?,inviteCode: freezed == inviteCode ? _self.inviteCode : inviteCode // ignore: cast_nullable_to_non_nullable
as String?,consentVersion: freezed == consentVersion ? _self.consentVersion : consentVersion // ignore: cast_nullable_to_non_nullable
as String?,consentAcceptedAt: freezed == consentAcceptedAt ? _self.consentAcceptedAt : consentAcceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,linkedAt: freezed == linkedAt ? _self.linkedAt : linkedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as AccountantLinkStatus,
  ));
}


}

// dart format on
