// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cloud_fiscal_year_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CloudTaxBracket {

 double get ratePercent; int get deductionInCents; int? get upperLimitInCents;
/// Create a copy of CloudTaxBracket
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CloudTaxBracketCopyWith<CloudTaxBracket> get copyWith => _$CloudTaxBracketCopyWithImpl<CloudTaxBracket>(this as CloudTaxBracket, _$identity);

  /// Serializes this CloudTaxBracket to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CloudTaxBracket&&(identical(other.ratePercent, ratePercent) || other.ratePercent == ratePercent)&&(identical(other.deductionInCents, deductionInCents) || other.deductionInCents == deductionInCents)&&(identical(other.upperLimitInCents, upperLimitInCents) || other.upperLimitInCents == upperLimitInCents));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ratePercent,deductionInCents,upperLimitInCents);

@override
String toString() {
  return 'CloudTaxBracket(ratePercent: $ratePercent, deductionInCents: $deductionInCents, upperLimitInCents: $upperLimitInCents)';
}


}

/// @nodoc
abstract mixin class $CloudTaxBracketCopyWith<$Res>  {
  factory $CloudTaxBracketCopyWith(CloudTaxBracket value, $Res Function(CloudTaxBracket) _then) = _$CloudTaxBracketCopyWithImpl;
@useResult
$Res call({
 double ratePercent, int deductionInCents, int? upperLimitInCents
});




}
/// @nodoc
class _$CloudTaxBracketCopyWithImpl<$Res>
    implements $CloudTaxBracketCopyWith<$Res> {
  _$CloudTaxBracketCopyWithImpl(this._self, this._then);

  final CloudTaxBracket _self;
  final $Res Function(CloudTaxBracket) _then;

/// Create a copy of CloudTaxBracket
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ratePercent = null,Object? deductionInCents = null,Object? upperLimitInCents = freezed,}) {
  return _then(_self.copyWith(
ratePercent: null == ratePercent ? _self.ratePercent : ratePercent // ignore: cast_nullable_to_non_nullable
as double,deductionInCents: null == deductionInCents ? _self.deductionInCents : deductionInCents // ignore: cast_nullable_to_non_nullable
as int,upperLimitInCents: freezed == upperLimitInCents ? _self.upperLimitInCents : upperLimitInCents // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [CloudTaxBracket].
extension CloudTaxBracketPatterns on CloudTaxBracket {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CloudTaxBracket value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CloudTaxBracket() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CloudTaxBracket value)  $default,){
final _that = this;
switch (_that) {
case _CloudTaxBracket():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CloudTaxBracket value)?  $default,){
final _that = this;
switch (_that) {
case _CloudTaxBracket() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double ratePercent,  int deductionInCents,  int? upperLimitInCents)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CloudTaxBracket() when $default != null:
return $default(_that.ratePercent,_that.deductionInCents,_that.upperLimitInCents);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double ratePercent,  int deductionInCents,  int? upperLimitInCents)  $default,) {final _that = this;
switch (_that) {
case _CloudTaxBracket():
return $default(_that.ratePercent,_that.deductionInCents,_that.upperLimitInCents);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double ratePercent,  int deductionInCents,  int? upperLimitInCents)?  $default,) {final _that = this;
switch (_that) {
case _CloudTaxBracket() when $default != null:
return $default(_that.ratePercent,_that.deductionInCents,_that.upperLimitInCents);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CloudTaxBracket extends CloudTaxBracket {
  const _CloudTaxBracket({required this.ratePercent, required this.deductionInCents, this.upperLimitInCents}): super._();
  factory _CloudTaxBracket.fromJson(Map<String, dynamic> json) => _$CloudTaxBracketFromJson(json);

@override final  double ratePercent;
@override final  int deductionInCents;
@override final  int? upperLimitInCents;

/// Create a copy of CloudTaxBracket
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CloudTaxBracketCopyWith<_CloudTaxBracket> get copyWith => __$CloudTaxBracketCopyWithImpl<_CloudTaxBracket>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CloudTaxBracketToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CloudTaxBracket&&(identical(other.ratePercent, ratePercent) || other.ratePercent == ratePercent)&&(identical(other.deductionInCents, deductionInCents) || other.deductionInCents == deductionInCents)&&(identical(other.upperLimitInCents, upperLimitInCents) || other.upperLimitInCents == upperLimitInCents));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ratePercent,deductionInCents,upperLimitInCents);

@override
String toString() {
  return 'CloudTaxBracket(ratePercent: $ratePercent, deductionInCents: $deductionInCents, upperLimitInCents: $upperLimitInCents)';
}


}

/// @nodoc
abstract mixin class _$CloudTaxBracketCopyWith<$Res> implements $CloudTaxBracketCopyWith<$Res> {
  factory _$CloudTaxBracketCopyWith(_CloudTaxBracket value, $Res Function(_CloudTaxBracket) _then) = __$CloudTaxBracketCopyWithImpl;
@override @useResult
$Res call({
 double ratePercent, int deductionInCents, int? upperLimitInCents
});




}
/// @nodoc
class __$CloudTaxBracketCopyWithImpl<$Res>
    implements _$CloudTaxBracketCopyWith<$Res> {
  __$CloudTaxBracketCopyWithImpl(this._self, this._then);

  final _CloudTaxBracket _self;
  final $Res Function(_CloudTaxBracket) _then;

/// Create a copy of CloudTaxBracket
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ratePercent = null,Object? deductionInCents = null,Object? upperLimitInCents = freezed,}) {
  return _then(_CloudTaxBracket(
ratePercent: null == ratePercent ? _self.ratePercent : ratePercent // ignore: cast_nullable_to_non_nullable
as double,deductionInCents: null == deductionInCents ? _self.deductionInCents : deductionInCents // ignore: cast_nullable_to_non_nullable
as int,upperLimitInCents: freezed == upperLimitInCents ? _self.upperLimitInCents : upperLimitInCents // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$CloudFiscalYearConfig {

 int get year; int get educationCapInCents; double get pgblRatePercent; int get dependentDeductionInCents; List<CloudTaxBracket> get brackets; double get simplifiedDiscountRatePercent; int get simplifiedDiscountCapInCents; bool get isProvisional; DateTime? get updatedAt;
/// Create a copy of CloudFiscalYearConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CloudFiscalYearConfigCopyWith<CloudFiscalYearConfig> get copyWith => _$CloudFiscalYearConfigCopyWithImpl<CloudFiscalYearConfig>(this as CloudFiscalYearConfig, _$identity);

  /// Serializes this CloudFiscalYearConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CloudFiscalYearConfig&&(identical(other.year, year) || other.year == year)&&(identical(other.educationCapInCents, educationCapInCents) || other.educationCapInCents == educationCapInCents)&&(identical(other.pgblRatePercent, pgblRatePercent) || other.pgblRatePercent == pgblRatePercent)&&(identical(other.dependentDeductionInCents, dependentDeductionInCents) || other.dependentDeductionInCents == dependentDeductionInCents)&&const DeepCollectionEquality().equals(other.brackets, brackets)&&(identical(other.simplifiedDiscountRatePercent, simplifiedDiscountRatePercent) || other.simplifiedDiscountRatePercent == simplifiedDiscountRatePercent)&&(identical(other.simplifiedDiscountCapInCents, simplifiedDiscountCapInCents) || other.simplifiedDiscountCapInCents == simplifiedDiscountCapInCents)&&(identical(other.isProvisional, isProvisional) || other.isProvisional == isProvisional)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,year,educationCapInCents,pgblRatePercent,dependentDeductionInCents,const DeepCollectionEquality().hash(brackets),simplifiedDiscountRatePercent,simplifiedDiscountCapInCents,isProvisional,updatedAt);

@override
String toString() {
  return 'CloudFiscalYearConfig(year: $year, educationCapInCents: $educationCapInCents, pgblRatePercent: $pgblRatePercent, dependentDeductionInCents: $dependentDeductionInCents, brackets: $brackets, simplifiedDiscountRatePercent: $simplifiedDiscountRatePercent, simplifiedDiscountCapInCents: $simplifiedDiscountCapInCents, isProvisional: $isProvisional, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $CloudFiscalYearConfigCopyWith<$Res>  {
  factory $CloudFiscalYearConfigCopyWith(CloudFiscalYearConfig value, $Res Function(CloudFiscalYearConfig) _then) = _$CloudFiscalYearConfigCopyWithImpl;
@useResult
$Res call({
 int year, int educationCapInCents, double pgblRatePercent, int dependentDeductionInCents, List<CloudTaxBracket> brackets, double simplifiedDiscountRatePercent, int simplifiedDiscountCapInCents, bool isProvisional, DateTime? updatedAt
});




}
/// @nodoc
class _$CloudFiscalYearConfigCopyWithImpl<$Res>
    implements $CloudFiscalYearConfigCopyWith<$Res> {
  _$CloudFiscalYearConfigCopyWithImpl(this._self, this._then);

  final CloudFiscalYearConfig _self;
  final $Res Function(CloudFiscalYearConfig) _then;

/// Create a copy of CloudFiscalYearConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? year = null,Object? educationCapInCents = null,Object? pgblRatePercent = null,Object? dependentDeductionInCents = null,Object? brackets = null,Object? simplifiedDiscountRatePercent = null,Object? simplifiedDiscountCapInCents = null,Object? isProvisional = null,Object? updatedAt = freezed,}) {
  return _then(_self.copyWith(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,educationCapInCents: null == educationCapInCents ? _self.educationCapInCents : educationCapInCents // ignore: cast_nullable_to_non_nullable
as int,pgblRatePercent: null == pgblRatePercent ? _self.pgblRatePercent : pgblRatePercent // ignore: cast_nullable_to_non_nullable
as double,dependentDeductionInCents: null == dependentDeductionInCents ? _self.dependentDeductionInCents : dependentDeductionInCents // ignore: cast_nullable_to_non_nullable
as int,brackets: null == brackets ? _self.brackets : brackets // ignore: cast_nullable_to_non_nullable
as List<CloudTaxBracket>,simplifiedDiscountRatePercent: null == simplifiedDiscountRatePercent ? _self.simplifiedDiscountRatePercent : simplifiedDiscountRatePercent // ignore: cast_nullable_to_non_nullable
as double,simplifiedDiscountCapInCents: null == simplifiedDiscountCapInCents ? _self.simplifiedDiscountCapInCents : simplifiedDiscountCapInCents // ignore: cast_nullable_to_non_nullable
as int,isProvisional: null == isProvisional ? _self.isProvisional : isProvisional // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [CloudFiscalYearConfig].
extension CloudFiscalYearConfigPatterns on CloudFiscalYearConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CloudFiscalYearConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CloudFiscalYearConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CloudFiscalYearConfig value)  $default,){
final _that = this;
switch (_that) {
case _CloudFiscalYearConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CloudFiscalYearConfig value)?  $default,){
final _that = this;
switch (_that) {
case _CloudFiscalYearConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int year,  int educationCapInCents,  double pgblRatePercent,  int dependentDeductionInCents,  List<CloudTaxBracket> brackets,  double simplifiedDiscountRatePercent,  int simplifiedDiscountCapInCents,  bool isProvisional,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CloudFiscalYearConfig() when $default != null:
return $default(_that.year,_that.educationCapInCents,_that.pgblRatePercent,_that.dependentDeductionInCents,_that.brackets,_that.simplifiedDiscountRatePercent,_that.simplifiedDiscountCapInCents,_that.isProvisional,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int year,  int educationCapInCents,  double pgblRatePercent,  int dependentDeductionInCents,  List<CloudTaxBracket> brackets,  double simplifiedDiscountRatePercent,  int simplifiedDiscountCapInCents,  bool isProvisional,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _CloudFiscalYearConfig():
return $default(_that.year,_that.educationCapInCents,_that.pgblRatePercent,_that.dependentDeductionInCents,_that.brackets,_that.simplifiedDiscountRatePercent,_that.simplifiedDiscountCapInCents,_that.isProvisional,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int year,  int educationCapInCents,  double pgblRatePercent,  int dependentDeductionInCents,  List<CloudTaxBracket> brackets,  double simplifiedDiscountRatePercent,  int simplifiedDiscountCapInCents,  bool isProvisional,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _CloudFiscalYearConfig() when $default != null:
return $default(_that.year,_that.educationCapInCents,_that.pgblRatePercent,_that.dependentDeductionInCents,_that.brackets,_that.simplifiedDiscountRatePercent,_that.simplifiedDiscountCapInCents,_that.isProvisional,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _CloudFiscalYearConfig extends CloudFiscalYearConfig {
  const _CloudFiscalYearConfig({required this.year, required this.educationCapInCents, required this.pgblRatePercent, required this.dependentDeductionInCents, required final  List<CloudTaxBracket> brackets, this.simplifiedDiscountRatePercent = 20, this.simplifiedDiscountCapInCents = 1675434, this.isProvisional = false, this.updatedAt}): _brackets = brackets,super._();
  factory _CloudFiscalYearConfig.fromJson(Map<String, dynamic> json) => _$CloudFiscalYearConfigFromJson(json);

@override final  int year;
@override final  int educationCapInCents;
@override final  double pgblRatePercent;
@override final  int dependentDeductionInCents;
 final  List<CloudTaxBracket> _brackets;
@override List<CloudTaxBracket> get brackets {
  if (_brackets is EqualUnmodifiableListView) return _brackets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_brackets);
}

@override@JsonKey() final  double simplifiedDiscountRatePercent;
@override@JsonKey() final  int simplifiedDiscountCapInCents;
@override@JsonKey() final  bool isProvisional;
@override final  DateTime? updatedAt;

/// Create a copy of CloudFiscalYearConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CloudFiscalYearConfigCopyWith<_CloudFiscalYearConfig> get copyWith => __$CloudFiscalYearConfigCopyWithImpl<_CloudFiscalYearConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CloudFiscalYearConfigToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CloudFiscalYearConfig&&(identical(other.year, year) || other.year == year)&&(identical(other.educationCapInCents, educationCapInCents) || other.educationCapInCents == educationCapInCents)&&(identical(other.pgblRatePercent, pgblRatePercent) || other.pgblRatePercent == pgblRatePercent)&&(identical(other.dependentDeductionInCents, dependentDeductionInCents) || other.dependentDeductionInCents == dependentDeductionInCents)&&const DeepCollectionEquality().equals(other._brackets, _brackets)&&(identical(other.simplifiedDiscountRatePercent, simplifiedDiscountRatePercent) || other.simplifiedDiscountRatePercent == simplifiedDiscountRatePercent)&&(identical(other.simplifiedDiscountCapInCents, simplifiedDiscountCapInCents) || other.simplifiedDiscountCapInCents == simplifiedDiscountCapInCents)&&(identical(other.isProvisional, isProvisional) || other.isProvisional == isProvisional)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,year,educationCapInCents,pgblRatePercent,dependentDeductionInCents,const DeepCollectionEquality().hash(_brackets),simplifiedDiscountRatePercent,simplifiedDiscountCapInCents,isProvisional,updatedAt);

@override
String toString() {
  return 'CloudFiscalYearConfig(year: $year, educationCapInCents: $educationCapInCents, pgblRatePercent: $pgblRatePercent, dependentDeductionInCents: $dependentDeductionInCents, brackets: $brackets, simplifiedDiscountRatePercent: $simplifiedDiscountRatePercent, simplifiedDiscountCapInCents: $simplifiedDiscountCapInCents, isProvisional: $isProvisional, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$CloudFiscalYearConfigCopyWith<$Res> implements $CloudFiscalYearConfigCopyWith<$Res> {
  factory _$CloudFiscalYearConfigCopyWith(_CloudFiscalYearConfig value, $Res Function(_CloudFiscalYearConfig) _then) = __$CloudFiscalYearConfigCopyWithImpl;
@override @useResult
$Res call({
 int year, int educationCapInCents, double pgblRatePercent, int dependentDeductionInCents, List<CloudTaxBracket> brackets, double simplifiedDiscountRatePercent, int simplifiedDiscountCapInCents, bool isProvisional, DateTime? updatedAt
});




}
/// @nodoc
class __$CloudFiscalYearConfigCopyWithImpl<$Res>
    implements _$CloudFiscalYearConfigCopyWith<$Res> {
  __$CloudFiscalYearConfigCopyWithImpl(this._self, this._then);

  final _CloudFiscalYearConfig _self;
  final $Res Function(_CloudFiscalYearConfig) _then;

/// Create a copy of CloudFiscalYearConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? year = null,Object? educationCapInCents = null,Object? pgblRatePercent = null,Object? dependentDeductionInCents = null,Object? brackets = null,Object? simplifiedDiscountRatePercent = null,Object? simplifiedDiscountCapInCents = null,Object? isProvisional = null,Object? updatedAt = freezed,}) {
  return _then(_CloudFiscalYearConfig(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,educationCapInCents: null == educationCapInCents ? _self.educationCapInCents : educationCapInCents // ignore: cast_nullable_to_non_nullable
as int,pgblRatePercent: null == pgblRatePercent ? _self.pgblRatePercent : pgblRatePercent // ignore: cast_nullable_to_non_nullable
as double,dependentDeductionInCents: null == dependentDeductionInCents ? _self.dependentDeductionInCents : dependentDeductionInCents // ignore: cast_nullable_to_non_nullable
as int,brackets: null == brackets ? _self._brackets : brackets // ignore: cast_nullable_to_non_nullable
as List<CloudTaxBracket>,simplifiedDiscountRatePercent: null == simplifiedDiscountRatePercent ? _self.simplifiedDiscountRatePercent : simplifiedDiscountRatePercent // ignore: cast_nullable_to_non_nullable
as double,simplifiedDiscountCapInCents: null == simplifiedDiscountCapInCents ? _self.simplifiedDiscountCapInCents : simplifiedDiscountCapInCents // ignore: cast_nullable_to_non_nullable
as int,isProvisional: null == isProvisional ? _self.isProvisional : isProvisional // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
