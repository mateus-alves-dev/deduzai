// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'share_card_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ShareCardData {

 int get fiscalYear; int get readinessScore; int get organizedReceiptsCount; int get activeCategoriesCount; int? get estimatedSavingsInCents; bool get showEstimatedSavings; ShareCardFormat get format;
/// Create a copy of ShareCardData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ShareCardDataCopyWith<ShareCardData> get copyWith => _$ShareCardDataCopyWithImpl<ShareCardData>(this as ShareCardData, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ShareCardData&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.readinessScore, readinessScore) || other.readinessScore == readinessScore)&&(identical(other.organizedReceiptsCount, organizedReceiptsCount) || other.organizedReceiptsCount == organizedReceiptsCount)&&(identical(other.activeCategoriesCount, activeCategoriesCount) || other.activeCategoriesCount == activeCategoriesCount)&&(identical(other.estimatedSavingsInCents, estimatedSavingsInCents) || other.estimatedSavingsInCents == estimatedSavingsInCents)&&(identical(other.showEstimatedSavings, showEstimatedSavings) || other.showEstimatedSavings == showEstimatedSavings)&&(identical(other.format, format) || other.format == format));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,readinessScore,organizedReceiptsCount,activeCategoriesCount,estimatedSavingsInCents,showEstimatedSavings,format);

@override
String toString() {
  return 'ShareCardData(fiscalYear: $fiscalYear, readinessScore: $readinessScore, organizedReceiptsCount: $organizedReceiptsCount, activeCategoriesCount: $activeCategoriesCount, estimatedSavingsInCents: $estimatedSavingsInCents, showEstimatedSavings: $showEstimatedSavings, format: $format)';
}


}

/// @nodoc
abstract mixin class $ShareCardDataCopyWith<$Res>  {
  factory $ShareCardDataCopyWith(ShareCardData value, $Res Function(ShareCardData) _then) = _$ShareCardDataCopyWithImpl;
@useResult
$Res call({
 int fiscalYear, int readinessScore, int organizedReceiptsCount, int activeCategoriesCount, int? estimatedSavingsInCents, bool showEstimatedSavings, ShareCardFormat format
});




}
/// @nodoc
class _$ShareCardDataCopyWithImpl<$Res>
    implements $ShareCardDataCopyWith<$Res> {
  _$ShareCardDataCopyWithImpl(this._self, this._then);

  final ShareCardData _self;
  final $Res Function(ShareCardData) _then;

/// Create a copy of ShareCardData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fiscalYear = null,Object? readinessScore = null,Object? organizedReceiptsCount = null,Object? activeCategoriesCount = null,Object? estimatedSavingsInCents = freezed,Object? showEstimatedSavings = null,Object? format = null,}) {
  return _then(_self.copyWith(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,readinessScore: null == readinessScore ? _self.readinessScore : readinessScore // ignore: cast_nullable_to_non_nullable
as int,organizedReceiptsCount: null == organizedReceiptsCount ? _self.organizedReceiptsCount : organizedReceiptsCount // ignore: cast_nullable_to_non_nullable
as int,activeCategoriesCount: null == activeCategoriesCount ? _self.activeCategoriesCount : activeCategoriesCount // ignore: cast_nullable_to_non_nullable
as int,estimatedSavingsInCents: freezed == estimatedSavingsInCents ? _self.estimatedSavingsInCents : estimatedSavingsInCents // ignore: cast_nullable_to_non_nullable
as int?,showEstimatedSavings: null == showEstimatedSavings ? _self.showEstimatedSavings : showEstimatedSavings // ignore: cast_nullable_to_non_nullable
as bool,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as ShareCardFormat,
  ));
}

}


/// Adds pattern-matching-related methods to [ShareCardData].
extension ShareCardDataPatterns on ShareCardData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ShareCardData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ShareCardData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ShareCardData value)  $default,){
final _that = this;
switch (_that) {
case _ShareCardData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ShareCardData value)?  $default,){
final _that = this;
switch (_that) {
case _ShareCardData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int fiscalYear,  int readinessScore,  int organizedReceiptsCount,  int activeCategoriesCount,  int? estimatedSavingsInCents,  bool showEstimatedSavings,  ShareCardFormat format)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ShareCardData() when $default != null:
return $default(_that.fiscalYear,_that.readinessScore,_that.organizedReceiptsCount,_that.activeCategoriesCount,_that.estimatedSavingsInCents,_that.showEstimatedSavings,_that.format);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int fiscalYear,  int readinessScore,  int organizedReceiptsCount,  int activeCategoriesCount,  int? estimatedSavingsInCents,  bool showEstimatedSavings,  ShareCardFormat format)  $default,) {final _that = this;
switch (_that) {
case _ShareCardData():
return $default(_that.fiscalYear,_that.readinessScore,_that.organizedReceiptsCount,_that.activeCategoriesCount,_that.estimatedSavingsInCents,_that.showEstimatedSavings,_that.format);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int fiscalYear,  int readinessScore,  int organizedReceiptsCount,  int activeCategoriesCount,  int? estimatedSavingsInCents,  bool showEstimatedSavings,  ShareCardFormat format)?  $default,) {final _that = this;
switch (_that) {
case _ShareCardData() when $default != null:
return $default(_that.fiscalYear,_that.readinessScore,_that.organizedReceiptsCount,_that.activeCategoriesCount,_that.estimatedSavingsInCents,_that.showEstimatedSavings,_that.format);case _:
  return null;

}
}

}

/// @nodoc


class _ShareCardData extends ShareCardData {
  const _ShareCardData({required this.fiscalYear, required this.readinessScore, required this.organizedReceiptsCount, required this.activeCategoriesCount, this.estimatedSavingsInCents, this.showEstimatedSavings = false, this.format = ShareCardFormat.square}): super._();
  

@override final  int fiscalYear;
@override final  int readinessScore;
@override final  int organizedReceiptsCount;
@override final  int activeCategoriesCount;
@override final  int? estimatedSavingsInCents;
@override@JsonKey() final  bool showEstimatedSavings;
@override@JsonKey() final  ShareCardFormat format;

/// Create a copy of ShareCardData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ShareCardDataCopyWith<_ShareCardData> get copyWith => __$ShareCardDataCopyWithImpl<_ShareCardData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ShareCardData&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.readinessScore, readinessScore) || other.readinessScore == readinessScore)&&(identical(other.organizedReceiptsCount, organizedReceiptsCount) || other.organizedReceiptsCount == organizedReceiptsCount)&&(identical(other.activeCategoriesCount, activeCategoriesCount) || other.activeCategoriesCount == activeCategoriesCount)&&(identical(other.estimatedSavingsInCents, estimatedSavingsInCents) || other.estimatedSavingsInCents == estimatedSavingsInCents)&&(identical(other.showEstimatedSavings, showEstimatedSavings) || other.showEstimatedSavings == showEstimatedSavings)&&(identical(other.format, format) || other.format == format));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,readinessScore,organizedReceiptsCount,activeCategoriesCount,estimatedSavingsInCents,showEstimatedSavings,format);

@override
String toString() {
  return 'ShareCardData(fiscalYear: $fiscalYear, readinessScore: $readinessScore, organizedReceiptsCount: $organizedReceiptsCount, activeCategoriesCount: $activeCategoriesCount, estimatedSavingsInCents: $estimatedSavingsInCents, showEstimatedSavings: $showEstimatedSavings, format: $format)';
}


}

/// @nodoc
abstract mixin class _$ShareCardDataCopyWith<$Res> implements $ShareCardDataCopyWith<$Res> {
  factory _$ShareCardDataCopyWith(_ShareCardData value, $Res Function(_ShareCardData) _then) = __$ShareCardDataCopyWithImpl;
@override @useResult
$Res call({
 int fiscalYear, int readinessScore, int organizedReceiptsCount, int activeCategoriesCount, int? estimatedSavingsInCents, bool showEstimatedSavings, ShareCardFormat format
});




}
/// @nodoc
class __$ShareCardDataCopyWithImpl<$Res>
    implements _$ShareCardDataCopyWith<$Res> {
  __$ShareCardDataCopyWithImpl(this._self, this._then);

  final _ShareCardData _self;
  final $Res Function(_ShareCardData) _then;

/// Create a copy of ShareCardData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fiscalYear = null,Object? readinessScore = null,Object? organizedReceiptsCount = null,Object? activeCategoriesCount = null,Object? estimatedSavingsInCents = freezed,Object? showEstimatedSavings = null,Object? format = null,}) {
  return _then(_ShareCardData(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,readinessScore: null == readinessScore ? _self.readinessScore : readinessScore // ignore: cast_nullable_to_non_nullable
as int,organizedReceiptsCount: null == organizedReceiptsCount ? _self.organizedReceiptsCount : organizedReceiptsCount // ignore: cast_nullable_to_non_nullable
as int,activeCategoriesCount: null == activeCategoriesCount ? _self.activeCategoriesCount : activeCategoriesCount // ignore: cast_nullable_to_non_nullable
as int,estimatedSavingsInCents: freezed == estimatedSavingsInCents ? _self.estimatedSavingsInCents : estimatedSavingsInCents // ignore: cast_nullable_to_non_nullable
as int?,showEstimatedSavings: null == showEstimatedSavings ? _self.showEstimatedSavings : showEstimatedSavings // ignore: cast_nullable_to_non_nullable
as bool,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as ShareCardFormat,
  ));
}


}

// dart format on
