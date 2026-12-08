// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'outbox_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OutboxItem {

 String get id; OutboxEntityType get entityType; String get entityId; OutboxOperation get operation; String get payloadJson; DateTime get createdAt; DateTime get updatedAt; int get attemptCount; DateTime? get nextRetryAt; String? get lastError; OutboxStatus get status;
/// Create a copy of OutboxItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutboxItemCopyWith<OutboxItem> get copyWith => _$OutboxItemCopyWithImpl<OutboxItem>(this as OutboxItem, _$identity);

  /// Serializes this OutboxItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutboxItem&&(identical(other.id, id) || other.id == id)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.entityId, entityId) || other.entityId == entityId)&&(identical(other.operation, operation) || other.operation == operation)&&(identical(other.payloadJson, payloadJson) || other.payloadJson == payloadJson)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.attemptCount, attemptCount) || other.attemptCount == attemptCount)&&(identical(other.nextRetryAt, nextRetryAt) || other.nextRetryAt == nextRetryAt)&&(identical(other.lastError, lastError) || other.lastError == lastError)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entityType,entityId,operation,payloadJson,createdAt,updatedAt,attemptCount,nextRetryAt,lastError,status);

@override
String toString() {
  return 'OutboxItem(id: $id, entityType: $entityType, entityId: $entityId, operation: $operation, payloadJson: $payloadJson, createdAt: $createdAt, updatedAt: $updatedAt, attemptCount: $attemptCount, nextRetryAt: $nextRetryAt, lastError: $lastError, status: $status)';
}


}

/// @nodoc
abstract mixin class $OutboxItemCopyWith<$Res>  {
  factory $OutboxItemCopyWith(OutboxItem value, $Res Function(OutboxItem) _then) = _$OutboxItemCopyWithImpl;
@useResult
$Res call({
 String id, OutboxEntityType entityType, String entityId, OutboxOperation operation, String payloadJson, DateTime createdAt, DateTime updatedAt, int attemptCount, DateTime? nextRetryAt, String? lastError, OutboxStatus status
});




}
/// @nodoc
class _$OutboxItemCopyWithImpl<$Res>
    implements $OutboxItemCopyWith<$Res> {
  _$OutboxItemCopyWithImpl(this._self, this._then);

  final OutboxItem _self;
  final $Res Function(OutboxItem) _then;

/// Create a copy of OutboxItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? entityType = null,Object? entityId = null,Object? operation = null,Object? payloadJson = null,Object? createdAt = null,Object? updatedAt = null,Object? attemptCount = null,Object? nextRetryAt = freezed,Object? lastError = freezed,Object? status = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as OutboxEntityType,entityId: null == entityId ? _self.entityId : entityId // ignore: cast_nullable_to_non_nullable
as String,operation: null == operation ? _self.operation : operation // ignore: cast_nullable_to_non_nullable
as OutboxOperation,payloadJson: null == payloadJson ? _self.payloadJson : payloadJson // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,attemptCount: null == attemptCount ? _self.attemptCount : attemptCount // ignore: cast_nullable_to_non_nullable
as int,nextRetryAt: freezed == nextRetryAt ? _self.nextRetryAt : nextRetryAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OutboxStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [OutboxItem].
extension OutboxItemPatterns on OutboxItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutboxItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutboxItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutboxItem value)  $default,){
final _that = this;
switch (_that) {
case _OutboxItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutboxItem value)?  $default,){
final _that = this;
switch (_that) {
case _OutboxItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  OutboxEntityType entityType,  String entityId,  OutboxOperation operation,  String payloadJson,  DateTime createdAt,  DateTime updatedAt,  int attemptCount,  DateTime? nextRetryAt,  String? lastError,  OutboxStatus status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutboxItem() when $default != null:
return $default(_that.id,_that.entityType,_that.entityId,_that.operation,_that.payloadJson,_that.createdAt,_that.updatedAt,_that.attemptCount,_that.nextRetryAt,_that.lastError,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  OutboxEntityType entityType,  String entityId,  OutboxOperation operation,  String payloadJson,  DateTime createdAt,  DateTime updatedAt,  int attemptCount,  DateTime? nextRetryAt,  String? lastError,  OutboxStatus status)  $default,) {final _that = this;
switch (_that) {
case _OutboxItem():
return $default(_that.id,_that.entityType,_that.entityId,_that.operation,_that.payloadJson,_that.createdAt,_that.updatedAt,_that.attemptCount,_that.nextRetryAt,_that.lastError,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  OutboxEntityType entityType,  String entityId,  OutboxOperation operation,  String payloadJson,  DateTime createdAt,  DateTime updatedAt,  int attemptCount,  DateTime? nextRetryAt,  String? lastError,  OutboxStatus status)?  $default,) {final _that = this;
switch (_that) {
case _OutboxItem() when $default != null:
return $default(_that.id,_that.entityType,_that.entityId,_that.operation,_that.payloadJson,_that.createdAt,_that.updatedAt,_that.attemptCount,_that.nextRetryAt,_that.lastError,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutboxItem extends OutboxItem {
  const _OutboxItem({required this.id, required this.entityType, required this.entityId, required this.operation, required this.payloadJson, required this.createdAt, required this.updatedAt, this.attemptCount = 0, this.nextRetryAt, this.lastError, this.status = OutboxStatus.pending}): super._();
  factory _OutboxItem.fromJson(Map<String, dynamic> json) => _$OutboxItemFromJson(json);

@override final  String id;
@override final  OutboxEntityType entityType;
@override final  String entityId;
@override final  OutboxOperation operation;
@override final  String payloadJson;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;
@override@JsonKey() final  int attemptCount;
@override final  DateTime? nextRetryAt;
@override final  String? lastError;
@override@JsonKey() final  OutboxStatus status;

/// Create a copy of OutboxItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutboxItemCopyWith<_OutboxItem> get copyWith => __$OutboxItemCopyWithImpl<_OutboxItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutboxItemToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutboxItem&&(identical(other.id, id) || other.id == id)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.entityId, entityId) || other.entityId == entityId)&&(identical(other.operation, operation) || other.operation == operation)&&(identical(other.payloadJson, payloadJson) || other.payloadJson == payloadJson)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.attemptCount, attemptCount) || other.attemptCount == attemptCount)&&(identical(other.nextRetryAt, nextRetryAt) || other.nextRetryAt == nextRetryAt)&&(identical(other.lastError, lastError) || other.lastError == lastError)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entityType,entityId,operation,payloadJson,createdAt,updatedAt,attemptCount,nextRetryAt,lastError,status);

@override
String toString() {
  return 'OutboxItem(id: $id, entityType: $entityType, entityId: $entityId, operation: $operation, payloadJson: $payloadJson, createdAt: $createdAt, updatedAt: $updatedAt, attemptCount: $attemptCount, nextRetryAt: $nextRetryAt, lastError: $lastError, status: $status)';
}


}

/// @nodoc
abstract mixin class _$OutboxItemCopyWith<$Res> implements $OutboxItemCopyWith<$Res> {
  factory _$OutboxItemCopyWith(_OutboxItem value, $Res Function(_OutboxItem) _then) = __$OutboxItemCopyWithImpl;
@override @useResult
$Res call({
 String id, OutboxEntityType entityType, String entityId, OutboxOperation operation, String payloadJson, DateTime createdAt, DateTime updatedAt, int attemptCount, DateTime? nextRetryAt, String? lastError, OutboxStatus status
});




}
/// @nodoc
class __$OutboxItemCopyWithImpl<$Res>
    implements _$OutboxItemCopyWith<$Res> {
  __$OutboxItemCopyWithImpl(this._self, this._then);

  final _OutboxItem _self;
  final $Res Function(_OutboxItem) _then;

/// Create a copy of OutboxItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? entityType = null,Object? entityId = null,Object? operation = null,Object? payloadJson = null,Object? createdAt = null,Object? updatedAt = null,Object? attemptCount = null,Object? nextRetryAt = freezed,Object? lastError = freezed,Object? status = null,}) {
  return _then(_OutboxItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as OutboxEntityType,entityId: null == entityId ? _self.entityId : entityId // ignore: cast_nullable_to_non_nullable
as String,operation: null == operation ? _self.operation : operation // ignore: cast_nullable_to_non_nullable
as OutboxOperation,payloadJson: null == payloadJson ? _self.payloadJson : payloadJson // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,attemptCount: null == attemptCount ? _self.attemptCount : attemptCount // ignore: cast_nullable_to_non_nullable
as int,nextRetryAt: freezed == nextRetryAt ? _self.nextRetryAt : nextRetryAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OutboxStatus,
  ));
}


}

// dart format on
