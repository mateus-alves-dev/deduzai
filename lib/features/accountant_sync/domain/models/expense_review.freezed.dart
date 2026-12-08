// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'expense_review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExpenseReview {

 String get expenseId; String get accountantId;// Freezed forwards @JsonKey from factory parameters to the generated field.
// ignore: invalid_annotation_target
@JsonKey(unknownEnumValue: ExpenseReviewStatus.pending) ExpenseReviewStatus get status; DateTime get reviewedAt; String? get note;// Freezed forwards @JsonKey from factory parameters to the generated field.
// ignore: invalid_annotation_target
@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DeductionCategory? get suggestedCategory; DateTime? get expenseUpdatedAtAtReview; bool get localResubmitted;
/// Create a copy of ExpenseReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExpenseReviewCopyWith<ExpenseReview> get copyWith => _$ExpenseReviewCopyWithImpl<ExpenseReview>(this as ExpenseReview, _$identity);

  /// Serializes this ExpenseReview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExpenseReview&&(identical(other.expenseId, expenseId) || other.expenseId == expenseId)&&(identical(other.accountantId, accountantId) || other.accountantId == accountantId)&&(identical(other.status, status) || other.status == status)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.suggestedCategory, suggestedCategory) || other.suggestedCategory == suggestedCategory)&&(identical(other.expenseUpdatedAtAtReview, expenseUpdatedAtAtReview) || other.expenseUpdatedAtAtReview == expenseUpdatedAtAtReview)&&(identical(other.localResubmitted, localResubmitted) || other.localResubmitted == localResubmitted));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expenseId,accountantId,status,reviewedAt,note,suggestedCategory,expenseUpdatedAtAtReview,localResubmitted);

@override
String toString() {
  return 'ExpenseReview(expenseId: $expenseId, accountantId: $accountantId, status: $status, reviewedAt: $reviewedAt, note: $note, suggestedCategory: $suggestedCategory, expenseUpdatedAtAtReview: $expenseUpdatedAtAtReview, localResubmitted: $localResubmitted)';
}


}

/// @nodoc
abstract mixin class $ExpenseReviewCopyWith<$Res>  {
  factory $ExpenseReviewCopyWith(ExpenseReview value, $Res Function(ExpenseReview) _then) = _$ExpenseReviewCopyWithImpl;
@useResult
$Res call({
 String expenseId, String accountantId,@JsonKey(unknownEnumValue: ExpenseReviewStatus.pending) ExpenseReviewStatus status, DateTime reviewedAt, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DeductionCategory? suggestedCategory, DateTime? expenseUpdatedAtAtReview, bool localResubmitted
});




}
/// @nodoc
class _$ExpenseReviewCopyWithImpl<$Res>
    implements $ExpenseReviewCopyWith<$Res> {
  _$ExpenseReviewCopyWithImpl(this._self, this._then);

  final ExpenseReview _self;
  final $Res Function(ExpenseReview) _then;

/// Create a copy of ExpenseReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expenseId = null,Object? accountantId = null,Object? status = null,Object? reviewedAt = null,Object? note = freezed,Object? suggestedCategory = freezed,Object? expenseUpdatedAtAtReview = freezed,Object? localResubmitted = null,}) {
  return _then(_self.copyWith(
expenseId: null == expenseId ? _self.expenseId : expenseId // ignore: cast_nullable_to_non_nullable
as String,accountantId: null == accountantId ? _self.accountantId : accountantId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ExpenseReviewStatus,reviewedAt: null == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,suggestedCategory: freezed == suggestedCategory ? _self.suggestedCategory : suggestedCategory // ignore: cast_nullable_to_non_nullable
as DeductionCategory?,expenseUpdatedAtAtReview: freezed == expenseUpdatedAtAtReview ? _self.expenseUpdatedAtAtReview : expenseUpdatedAtAtReview // ignore: cast_nullable_to_non_nullable
as DateTime?,localResubmitted: null == localResubmitted ? _self.localResubmitted : localResubmitted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ExpenseReview].
extension ExpenseReviewPatterns on ExpenseReview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExpenseReview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExpenseReview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExpenseReview value)  $default,){
final _that = this;
switch (_that) {
case _ExpenseReview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExpenseReview value)?  $default,){
final _that = this;
switch (_that) {
case _ExpenseReview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String expenseId,  String accountantId, @JsonKey(unknownEnumValue: ExpenseReviewStatus.pending)  ExpenseReviewStatus status,  DateTime reviewedAt,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DeductionCategory? suggestedCategory,  DateTime? expenseUpdatedAtAtReview,  bool localResubmitted)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExpenseReview() when $default != null:
return $default(_that.expenseId,_that.accountantId,_that.status,_that.reviewedAt,_that.note,_that.suggestedCategory,_that.expenseUpdatedAtAtReview,_that.localResubmitted);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String expenseId,  String accountantId, @JsonKey(unknownEnumValue: ExpenseReviewStatus.pending)  ExpenseReviewStatus status,  DateTime reviewedAt,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DeductionCategory? suggestedCategory,  DateTime? expenseUpdatedAtAtReview,  bool localResubmitted)  $default,) {final _that = this;
switch (_that) {
case _ExpenseReview():
return $default(_that.expenseId,_that.accountantId,_that.status,_that.reviewedAt,_that.note,_that.suggestedCategory,_that.expenseUpdatedAtAtReview,_that.localResubmitted);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String expenseId,  String accountantId, @JsonKey(unknownEnumValue: ExpenseReviewStatus.pending)  ExpenseReviewStatus status,  DateTime reviewedAt,  String? note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  DeductionCategory? suggestedCategory,  DateTime? expenseUpdatedAtAtReview,  bool localResubmitted)?  $default,) {final _that = this;
switch (_that) {
case _ExpenseReview() when $default != null:
return $default(_that.expenseId,_that.accountantId,_that.status,_that.reviewedAt,_that.note,_that.suggestedCategory,_that.expenseUpdatedAtAtReview,_that.localResubmitted);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExpenseReview extends ExpenseReview {
  const _ExpenseReview({required this.expenseId, required this.accountantId, @JsonKey(unknownEnumValue: ExpenseReviewStatus.pending) required this.status, required this.reviewedAt, this.note, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.suggestedCategory, this.expenseUpdatedAtAtReview, this.localResubmitted = false}): super._();
  factory _ExpenseReview.fromJson(Map<String, dynamic> json) => _$ExpenseReviewFromJson(json);

@override final  String expenseId;
@override final  String accountantId;
// Freezed forwards @JsonKey from factory parameters to the generated field.
// ignore: invalid_annotation_target
@override@JsonKey(unknownEnumValue: ExpenseReviewStatus.pending) final  ExpenseReviewStatus status;
@override final  DateTime reviewedAt;
@override final  String? note;
// Freezed forwards @JsonKey from factory parameters to the generated field.
// ignore: invalid_annotation_target
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  DeductionCategory? suggestedCategory;
@override final  DateTime? expenseUpdatedAtAtReview;
@override@JsonKey() final  bool localResubmitted;

/// Create a copy of ExpenseReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExpenseReviewCopyWith<_ExpenseReview> get copyWith => __$ExpenseReviewCopyWithImpl<_ExpenseReview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExpenseReviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExpenseReview&&(identical(other.expenseId, expenseId) || other.expenseId == expenseId)&&(identical(other.accountantId, accountantId) || other.accountantId == accountantId)&&(identical(other.status, status) || other.status == status)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.suggestedCategory, suggestedCategory) || other.suggestedCategory == suggestedCategory)&&(identical(other.expenseUpdatedAtAtReview, expenseUpdatedAtAtReview) || other.expenseUpdatedAtAtReview == expenseUpdatedAtAtReview)&&(identical(other.localResubmitted, localResubmitted) || other.localResubmitted == localResubmitted));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expenseId,accountantId,status,reviewedAt,note,suggestedCategory,expenseUpdatedAtAtReview,localResubmitted);

@override
String toString() {
  return 'ExpenseReview(expenseId: $expenseId, accountantId: $accountantId, status: $status, reviewedAt: $reviewedAt, note: $note, suggestedCategory: $suggestedCategory, expenseUpdatedAtAtReview: $expenseUpdatedAtAtReview, localResubmitted: $localResubmitted)';
}


}

/// @nodoc
abstract mixin class _$ExpenseReviewCopyWith<$Res> implements $ExpenseReviewCopyWith<$Res> {
  factory _$ExpenseReviewCopyWith(_ExpenseReview value, $Res Function(_ExpenseReview) _then) = __$ExpenseReviewCopyWithImpl;
@override @useResult
$Res call({
 String expenseId, String accountantId,@JsonKey(unknownEnumValue: ExpenseReviewStatus.pending) ExpenseReviewStatus status, DateTime reviewedAt, String? note,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) DeductionCategory? suggestedCategory, DateTime? expenseUpdatedAtAtReview, bool localResubmitted
});




}
/// @nodoc
class __$ExpenseReviewCopyWithImpl<$Res>
    implements _$ExpenseReviewCopyWith<$Res> {
  __$ExpenseReviewCopyWithImpl(this._self, this._then);

  final _ExpenseReview _self;
  final $Res Function(_ExpenseReview) _then;

/// Create a copy of ExpenseReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expenseId = null,Object? accountantId = null,Object? status = null,Object? reviewedAt = null,Object? note = freezed,Object? suggestedCategory = freezed,Object? expenseUpdatedAtAtReview = freezed,Object? localResubmitted = null,}) {
  return _then(_ExpenseReview(
expenseId: null == expenseId ? _self.expenseId : expenseId // ignore: cast_nullable_to_non_nullable
as String,accountantId: null == accountantId ? _self.accountantId : accountantId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ExpenseReviewStatus,reviewedAt: null == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,suggestedCategory: freezed == suggestedCategory ? _self.suggestedCategory : suggestedCategory // ignore: cast_nullable_to_non_nullable
as DeductionCategory?,expenseUpdatedAtAtReview: freezed == expenseUpdatedAtAtReview ? _self.expenseUpdatedAtAtReview : expenseUpdatedAtAtReview // ignore: cast_nullable_to_non_nullable
as DateTime?,localResubmitted: null == localResubmitted ? _self.localResubmitted : localResubmitted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
