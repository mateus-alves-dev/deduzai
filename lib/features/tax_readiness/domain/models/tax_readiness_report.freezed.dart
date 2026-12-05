// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tax_readiness_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MissingReceiptIssue {

 Expense get expense; MissingReceiptReason get reason;
/// Create a copy of MissingReceiptIssue
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MissingReceiptIssueCopyWith<MissingReceiptIssue> get copyWith => _$MissingReceiptIssueCopyWithImpl<MissingReceiptIssue>(this as MissingReceiptIssue, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MissingReceiptIssue&&const DeepCollectionEquality().equals(other.expense, expense)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(expense),reason);

@override
String toString() {
  return 'MissingReceiptIssue(expense: $expense, reason: $reason)';
}


}

/// @nodoc
abstract mixin class $MissingReceiptIssueCopyWith<$Res>  {
  factory $MissingReceiptIssueCopyWith(MissingReceiptIssue value, $Res Function(MissingReceiptIssue) _then) = _$MissingReceiptIssueCopyWithImpl;
@useResult
$Res call({
 Expense expense, MissingReceiptReason reason
});




}
/// @nodoc
class _$MissingReceiptIssueCopyWithImpl<$Res>
    implements $MissingReceiptIssueCopyWith<$Res> {
  _$MissingReceiptIssueCopyWithImpl(this._self, this._then);

  final MissingReceiptIssue _self;
  final $Res Function(MissingReceiptIssue) _then;

/// Create a copy of MissingReceiptIssue
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expense = freezed,Object? reason = null,}) {
  return _then(_self.copyWith(
expense: freezed == expense ? _self.expense : expense // ignore: cast_nullable_to_non_nullable
as Expense,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as MissingReceiptReason,
  ));
}

}


/// Adds pattern-matching-related methods to [MissingReceiptIssue].
extension MissingReceiptIssuePatterns on MissingReceiptIssue {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MissingReceiptIssue value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MissingReceiptIssue() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MissingReceiptIssue value)  $default,){
final _that = this;
switch (_that) {
case _MissingReceiptIssue():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MissingReceiptIssue value)?  $default,){
final _that = this;
switch (_that) {
case _MissingReceiptIssue() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Expense expense,  MissingReceiptReason reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MissingReceiptIssue() when $default != null:
return $default(_that.expense,_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Expense expense,  MissingReceiptReason reason)  $default,) {final _that = this;
switch (_that) {
case _MissingReceiptIssue():
return $default(_that.expense,_that.reason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Expense expense,  MissingReceiptReason reason)?  $default,) {final _that = this;
switch (_that) {
case _MissingReceiptIssue() when $default != null:
return $default(_that.expense,_that.reason);case _:
  return null;

}
}

}

/// @nodoc


class _MissingReceiptIssue implements MissingReceiptIssue {
  const _MissingReceiptIssue({required this.expense, required this.reason});
  

@override final  Expense expense;
@override final  MissingReceiptReason reason;

/// Create a copy of MissingReceiptIssue
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MissingReceiptIssueCopyWith<_MissingReceiptIssue> get copyWith => __$MissingReceiptIssueCopyWithImpl<_MissingReceiptIssue>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MissingReceiptIssue&&const DeepCollectionEquality().equals(other.expense, expense)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(expense),reason);

@override
String toString() {
  return 'MissingReceiptIssue(expense: $expense, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$MissingReceiptIssueCopyWith<$Res> implements $MissingReceiptIssueCopyWith<$Res> {
  factory _$MissingReceiptIssueCopyWith(_MissingReceiptIssue value, $Res Function(_MissingReceiptIssue) _then) = __$MissingReceiptIssueCopyWithImpl;
@override @useResult
$Res call({
 Expense expense, MissingReceiptReason reason
});




}
/// @nodoc
class __$MissingReceiptIssueCopyWithImpl<$Res>
    implements _$MissingReceiptIssueCopyWith<$Res> {
  __$MissingReceiptIssueCopyWithImpl(this._self, this._then);

  final _MissingReceiptIssue _self;
  final $Res Function(_MissingReceiptIssue) _then;

/// Create a copy of MissingReceiptIssue
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expense = freezed,Object? reason = null,}) {
  return _then(_MissingReceiptIssue(
expense: freezed == expense ? _self.expense : expense // ignore: cast_nullable_to_non_nullable
as Expense,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as MissingReceiptReason,
  ));
}


}

/// @nodoc
mixin _$MissingProviderInfoIssue {

 Expense get expense; bool get missingCnpj; bool get missingBeneficiario;
/// Create a copy of MissingProviderInfoIssue
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MissingProviderInfoIssueCopyWith<MissingProviderInfoIssue> get copyWith => _$MissingProviderInfoIssueCopyWithImpl<MissingProviderInfoIssue>(this as MissingProviderInfoIssue, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MissingProviderInfoIssue&&const DeepCollectionEquality().equals(other.expense, expense)&&(identical(other.missingCnpj, missingCnpj) || other.missingCnpj == missingCnpj)&&(identical(other.missingBeneficiario, missingBeneficiario) || other.missingBeneficiario == missingBeneficiario));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(expense),missingCnpj,missingBeneficiario);

@override
String toString() {
  return 'MissingProviderInfoIssue(expense: $expense, missingCnpj: $missingCnpj, missingBeneficiario: $missingBeneficiario)';
}


}

/// @nodoc
abstract mixin class $MissingProviderInfoIssueCopyWith<$Res>  {
  factory $MissingProviderInfoIssueCopyWith(MissingProviderInfoIssue value, $Res Function(MissingProviderInfoIssue) _then) = _$MissingProviderInfoIssueCopyWithImpl;
@useResult
$Res call({
 Expense expense, bool missingCnpj, bool missingBeneficiario
});




}
/// @nodoc
class _$MissingProviderInfoIssueCopyWithImpl<$Res>
    implements $MissingProviderInfoIssueCopyWith<$Res> {
  _$MissingProviderInfoIssueCopyWithImpl(this._self, this._then);

  final MissingProviderInfoIssue _self;
  final $Res Function(MissingProviderInfoIssue) _then;

/// Create a copy of MissingProviderInfoIssue
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expense = freezed,Object? missingCnpj = null,Object? missingBeneficiario = null,}) {
  return _then(_self.copyWith(
expense: freezed == expense ? _self.expense : expense // ignore: cast_nullable_to_non_nullable
as Expense,missingCnpj: null == missingCnpj ? _self.missingCnpj : missingCnpj // ignore: cast_nullable_to_non_nullable
as bool,missingBeneficiario: null == missingBeneficiario ? _self.missingBeneficiario : missingBeneficiario // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [MissingProviderInfoIssue].
extension MissingProviderInfoIssuePatterns on MissingProviderInfoIssue {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MissingProviderInfoIssue value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MissingProviderInfoIssue() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MissingProviderInfoIssue value)  $default,){
final _that = this;
switch (_that) {
case _MissingProviderInfoIssue():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MissingProviderInfoIssue value)?  $default,){
final _that = this;
switch (_that) {
case _MissingProviderInfoIssue() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Expense expense,  bool missingCnpj,  bool missingBeneficiario)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MissingProviderInfoIssue() when $default != null:
return $default(_that.expense,_that.missingCnpj,_that.missingBeneficiario);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Expense expense,  bool missingCnpj,  bool missingBeneficiario)  $default,) {final _that = this;
switch (_that) {
case _MissingProviderInfoIssue():
return $default(_that.expense,_that.missingCnpj,_that.missingBeneficiario);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Expense expense,  bool missingCnpj,  bool missingBeneficiario)?  $default,) {final _that = this;
switch (_that) {
case _MissingProviderInfoIssue() when $default != null:
return $default(_that.expense,_that.missingCnpj,_that.missingBeneficiario);case _:
  return null;

}
}

}

/// @nodoc


class _MissingProviderInfoIssue implements MissingProviderInfoIssue {
  const _MissingProviderInfoIssue({required this.expense, required this.missingCnpj, required this.missingBeneficiario});
  

@override final  Expense expense;
@override final  bool missingCnpj;
@override final  bool missingBeneficiario;

/// Create a copy of MissingProviderInfoIssue
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MissingProviderInfoIssueCopyWith<_MissingProviderInfoIssue> get copyWith => __$MissingProviderInfoIssueCopyWithImpl<_MissingProviderInfoIssue>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MissingProviderInfoIssue&&const DeepCollectionEquality().equals(other.expense, expense)&&(identical(other.missingCnpj, missingCnpj) || other.missingCnpj == missingCnpj)&&(identical(other.missingBeneficiario, missingBeneficiario) || other.missingBeneficiario == missingBeneficiario));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(expense),missingCnpj,missingBeneficiario);

@override
String toString() {
  return 'MissingProviderInfoIssue(expense: $expense, missingCnpj: $missingCnpj, missingBeneficiario: $missingBeneficiario)';
}


}

/// @nodoc
abstract mixin class _$MissingProviderInfoIssueCopyWith<$Res> implements $MissingProviderInfoIssueCopyWith<$Res> {
  factory _$MissingProviderInfoIssueCopyWith(_MissingProviderInfoIssue value, $Res Function(_MissingProviderInfoIssue) _then) = __$MissingProviderInfoIssueCopyWithImpl;
@override @useResult
$Res call({
 Expense expense, bool missingCnpj, bool missingBeneficiario
});




}
/// @nodoc
class __$MissingProviderInfoIssueCopyWithImpl<$Res>
    implements _$MissingProviderInfoIssueCopyWith<$Res> {
  __$MissingProviderInfoIssueCopyWithImpl(this._self, this._then);

  final _MissingProviderInfoIssue _self;
  final $Res Function(_MissingProviderInfoIssue) _then;

/// Create a copy of MissingProviderInfoIssue
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expense = freezed,Object? missingCnpj = null,Object? missingBeneficiario = null,}) {
  return _then(_MissingProviderInfoIssue(
expense: freezed == expense ? _self.expense : expense // ignore: cast_nullable_to_non_nullable
as Expense,missingCnpj: null == missingCnpj ? _self.missingCnpj : missingCnpj // ignore: cast_nullable_to_non_nullable
as bool,missingBeneficiario: null == missingBeneficiario ? _self.missingBeneficiario : missingBeneficiario // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$PendingRecurringIssue {

 RecurringExpense get template; List<DateTime> get dueDates;
/// Create a copy of PendingRecurringIssue
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingRecurringIssueCopyWith<PendingRecurringIssue> get copyWith => _$PendingRecurringIssueCopyWithImpl<PendingRecurringIssue>(this as PendingRecurringIssue, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingRecurringIssue&&const DeepCollectionEquality().equals(other.template, template)&&const DeepCollectionEquality().equals(other.dueDates, dueDates));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(template),const DeepCollectionEquality().hash(dueDates));

@override
String toString() {
  return 'PendingRecurringIssue(template: $template, dueDates: $dueDates)';
}


}

/// @nodoc
abstract mixin class $PendingRecurringIssueCopyWith<$Res>  {
  factory $PendingRecurringIssueCopyWith(PendingRecurringIssue value, $Res Function(PendingRecurringIssue) _then) = _$PendingRecurringIssueCopyWithImpl;
@useResult
$Res call({
 RecurringExpense template, List<DateTime> dueDates
});




}
/// @nodoc
class _$PendingRecurringIssueCopyWithImpl<$Res>
    implements $PendingRecurringIssueCopyWith<$Res> {
  _$PendingRecurringIssueCopyWithImpl(this._self, this._then);

  final PendingRecurringIssue _self;
  final $Res Function(PendingRecurringIssue) _then;

/// Create a copy of PendingRecurringIssue
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? template = freezed,Object? dueDates = null,}) {
  return _then(_self.copyWith(
template: freezed == template ? _self.template : template // ignore: cast_nullable_to_non_nullable
as RecurringExpense,dueDates: null == dueDates ? _self.dueDates : dueDates // ignore: cast_nullable_to_non_nullable
as List<DateTime>,
  ));
}

}


/// Adds pattern-matching-related methods to [PendingRecurringIssue].
extension PendingRecurringIssuePatterns on PendingRecurringIssue {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingRecurringIssue value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingRecurringIssue() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingRecurringIssue value)  $default,){
final _that = this;
switch (_that) {
case _PendingRecurringIssue():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingRecurringIssue value)?  $default,){
final _that = this;
switch (_that) {
case _PendingRecurringIssue() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( RecurringExpense template,  List<DateTime> dueDates)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingRecurringIssue() when $default != null:
return $default(_that.template,_that.dueDates);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( RecurringExpense template,  List<DateTime> dueDates)  $default,) {final _that = this;
switch (_that) {
case _PendingRecurringIssue():
return $default(_that.template,_that.dueDates);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( RecurringExpense template,  List<DateTime> dueDates)?  $default,) {final _that = this;
switch (_that) {
case _PendingRecurringIssue() when $default != null:
return $default(_that.template,_that.dueDates);case _:
  return null;

}
}

}

/// @nodoc


class _PendingRecurringIssue extends PendingRecurringIssue {
  const _PendingRecurringIssue({required this.template, required final  List<DateTime> dueDates}): _dueDates = dueDates,super._();
  

@override final  RecurringExpense template;
 final  List<DateTime> _dueDates;
@override List<DateTime> get dueDates {
  if (_dueDates is EqualUnmodifiableListView) return _dueDates;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dueDates);
}


/// Create a copy of PendingRecurringIssue
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingRecurringIssueCopyWith<_PendingRecurringIssue> get copyWith => __$PendingRecurringIssueCopyWithImpl<_PendingRecurringIssue>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingRecurringIssue&&const DeepCollectionEquality().equals(other.template, template)&&const DeepCollectionEquality().equals(other._dueDates, _dueDates));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(template),const DeepCollectionEquality().hash(_dueDates));

@override
String toString() {
  return 'PendingRecurringIssue(template: $template, dueDates: $dueDates)';
}


}

/// @nodoc
abstract mixin class _$PendingRecurringIssueCopyWith<$Res> implements $PendingRecurringIssueCopyWith<$Res> {
  factory _$PendingRecurringIssueCopyWith(_PendingRecurringIssue value, $Res Function(_PendingRecurringIssue) _then) = __$PendingRecurringIssueCopyWithImpl;
@override @useResult
$Res call({
 RecurringExpense template, List<DateTime> dueDates
});




}
/// @nodoc
class __$PendingRecurringIssueCopyWithImpl<$Res>
    implements _$PendingRecurringIssueCopyWith<$Res> {
  __$PendingRecurringIssueCopyWithImpl(this._self, this._then);

  final _PendingRecurringIssue _self;
  final $Res Function(_PendingRecurringIssue) _then;

/// Create a copy of PendingRecurringIssue
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? template = freezed,Object? dueDates = null,}) {
  return _then(_PendingRecurringIssue(
template: freezed == template ? _self.template : template // ignore: cast_nullable_to_non_nullable
as RecurringExpense,dueDates: null == dueDates ? _self._dueDates : dueDates // ignore: cast_nullable_to_non_nullable
as List<DateTime>,
  ));
}


}

/// @nodoc
mixin _$DuplicateExpenseGroup {

 DateTime get date; int get amountInCents; DeductionCategory get category; List<Expense> get expenses;
/// Create a copy of DuplicateExpenseGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DuplicateExpenseGroupCopyWith<DuplicateExpenseGroup> get copyWith => _$DuplicateExpenseGroupCopyWithImpl<DuplicateExpenseGroup>(this as DuplicateExpenseGroup, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DuplicateExpenseGroup&&(identical(other.date, date) || other.date == date)&&(identical(other.amountInCents, amountInCents) || other.amountInCents == amountInCents)&&(identical(other.category, category) || other.category == category)&&const DeepCollectionEquality().equals(other.expenses, expenses));
}


@override
int get hashCode => Object.hash(runtimeType,date,amountInCents,category,const DeepCollectionEquality().hash(expenses));

@override
String toString() {
  return 'DuplicateExpenseGroup(date: $date, amountInCents: $amountInCents, category: $category, expenses: $expenses)';
}


}

/// @nodoc
abstract mixin class $DuplicateExpenseGroupCopyWith<$Res>  {
  factory $DuplicateExpenseGroupCopyWith(DuplicateExpenseGroup value, $Res Function(DuplicateExpenseGroup) _then) = _$DuplicateExpenseGroupCopyWithImpl;
@useResult
$Res call({
 DateTime date, int amountInCents, DeductionCategory category, List<Expense> expenses
});




}
/// @nodoc
class _$DuplicateExpenseGroupCopyWithImpl<$Res>
    implements $DuplicateExpenseGroupCopyWith<$Res> {
  _$DuplicateExpenseGroupCopyWithImpl(this._self, this._then);

  final DuplicateExpenseGroup _self;
  final $Res Function(DuplicateExpenseGroup) _then;

/// Create a copy of DuplicateExpenseGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? amountInCents = null,Object? category = null,Object? expenses = null,}) {
  return _then(_self.copyWith(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,amountInCents: null == amountInCents ? _self.amountInCents : amountInCents // ignore: cast_nullable_to_non_nullable
as int,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as DeductionCategory,expenses: null == expenses ? _self.expenses : expenses // ignore: cast_nullable_to_non_nullable
as List<Expense>,
  ));
}

}


/// Adds pattern-matching-related methods to [DuplicateExpenseGroup].
extension DuplicateExpenseGroupPatterns on DuplicateExpenseGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DuplicateExpenseGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DuplicateExpenseGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DuplicateExpenseGroup value)  $default,){
final _that = this;
switch (_that) {
case _DuplicateExpenseGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DuplicateExpenseGroup value)?  $default,){
final _that = this;
switch (_that) {
case _DuplicateExpenseGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  int amountInCents,  DeductionCategory category,  List<Expense> expenses)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DuplicateExpenseGroup() when $default != null:
return $default(_that.date,_that.amountInCents,_that.category,_that.expenses);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  int amountInCents,  DeductionCategory category,  List<Expense> expenses)  $default,) {final _that = this;
switch (_that) {
case _DuplicateExpenseGroup():
return $default(_that.date,_that.amountInCents,_that.category,_that.expenses);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  int amountInCents,  DeductionCategory category,  List<Expense> expenses)?  $default,) {final _that = this;
switch (_that) {
case _DuplicateExpenseGroup() when $default != null:
return $default(_that.date,_that.amountInCents,_that.category,_that.expenses);case _:
  return null;

}
}

}

/// @nodoc


class _DuplicateExpenseGroup implements DuplicateExpenseGroup {
  const _DuplicateExpenseGroup({required this.date, required this.amountInCents, required this.category, required final  List<Expense> expenses}): _expenses = expenses;
  

@override final  DateTime date;
@override final  int amountInCents;
@override final  DeductionCategory category;
 final  List<Expense> _expenses;
@override List<Expense> get expenses {
  if (_expenses is EqualUnmodifiableListView) return _expenses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_expenses);
}


/// Create a copy of DuplicateExpenseGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DuplicateExpenseGroupCopyWith<_DuplicateExpenseGroup> get copyWith => __$DuplicateExpenseGroupCopyWithImpl<_DuplicateExpenseGroup>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DuplicateExpenseGroup&&(identical(other.date, date) || other.date == date)&&(identical(other.amountInCents, amountInCents) || other.amountInCents == amountInCents)&&(identical(other.category, category) || other.category == category)&&const DeepCollectionEquality().equals(other._expenses, _expenses));
}


@override
int get hashCode => Object.hash(runtimeType,date,amountInCents,category,const DeepCollectionEquality().hash(_expenses));

@override
String toString() {
  return 'DuplicateExpenseGroup(date: $date, amountInCents: $amountInCents, category: $category, expenses: $expenses)';
}


}

/// @nodoc
abstract mixin class _$DuplicateExpenseGroupCopyWith<$Res> implements $DuplicateExpenseGroupCopyWith<$Res> {
  factory _$DuplicateExpenseGroupCopyWith(_DuplicateExpenseGroup value, $Res Function(_DuplicateExpenseGroup) _then) = __$DuplicateExpenseGroupCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, int amountInCents, DeductionCategory category, List<Expense> expenses
});




}
/// @nodoc
class __$DuplicateExpenseGroupCopyWithImpl<$Res>
    implements _$DuplicateExpenseGroupCopyWith<$Res> {
  __$DuplicateExpenseGroupCopyWithImpl(this._self, this._then);

  final _DuplicateExpenseGroup _self;
  final $Res Function(_DuplicateExpenseGroup) _then;

/// Create a copy of DuplicateExpenseGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? amountInCents = null,Object? category = null,Object? expenses = null,}) {
  return _then(_DuplicateExpenseGroup(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,amountInCents: null == amountInCents ? _self.amountInCents : amountInCents // ignore: cast_nullable_to_non_nullable
as int,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as DeductionCategory,expenses: null == expenses ? _self._expenses : expenses // ignore: cast_nullable_to_non_nullable
as List<Expense>,
  ));
}


}

/// @nodoc
mixin _$TaxReadinessReport {

 int get fiscalYear; int get score; int get evaluatedExpenseCount; bool get isEmpty; List<MissingReceiptIssue> get missingReceipts; List<MissingProviderInfoIssue> get missingProviderInfo; List<PendingRecurringIssue> get pendingRecurring; List<DuplicateExpenseGroup> get duplicateGroups;
/// Create a copy of TaxReadinessReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaxReadinessReportCopyWith<TaxReadinessReport> get copyWith => _$TaxReadinessReportCopyWithImpl<TaxReadinessReport>(this as TaxReadinessReport, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaxReadinessReport&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.score, score) || other.score == score)&&(identical(other.evaluatedExpenseCount, evaluatedExpenseCount) || other.evaluatedExpenseCount == evaluatedExpenseCount)&&(identical(other.isEmpty, isEmpty) || other.isEmpty == isEmpty)&&const DeepCollectionEquality().equals(other.missingReceipts, missingReceipts)&&const DeepCollectionEquality().equals(other.missingProviderInfo, missingProviderInfo)&&const DeepCollectionEquality().equals(other.pendingRecurring, pendingRecurring)&&const DeepCollectionEquality().equals(other.duplicateGroups, duplicateGroups));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,score,evaluatedExpenseCount,isEmpty,const DeepCollectionEquality().hash(missingReceipts),const DeepCollectionEquality().hash(missingProviderInfo),const DeepCollectionEquality().hash(pendingRecurring),const DeepCollectionEquality().hash(duplicateGroups));

@override
String toString() {
  return 'TaxReadinessReport(fiscalYear: $fiscalYear, score: $score, evaluatedExpenseCount: $evaluatedExpenseCount, isEmpty: $isEmpty, missingReceipts: $missingReceipts, missingProviderInfo: $missingProviderInfo, pendingRecurring: $pendingRecurring, duplicateGroups: $duplicateGroups)';
}


}

/// @nodoc
abstract mixin class $TaxReadinessReportCopyWith<$Res>  {
  factory $TaxReadinessReportCopyWith(TaxReadinessReport value, $Res Function(TaxReadinessReport) _then) = _$TaxReadinessReportCopyWithImpl;
@useResult
$Res call({
 int fiscalYear, int score, int evaluatedExpenseCount, bool isEmpty, List<MissingReceiptIssue> missingReceipts, List<MissingProviderInfoIssue> missingProviderInfo, List<PendingRecurringIssue> pendingRecurring, List<DuplicateExpenseGroup> duplicateGroups
});




}
/// @nodoc
class _$TaxReadinessReportCopyWithImpl<$Res>
    implements $TaxReadinessReportCopyWith<$Res> {
  _$TaxReadinessReportCopyWithImpl(this._self, this._then);

  final TaxReadinessReport _self;
  final $Res Function(TaxReadinessReport) _then;

/// Create a copy of TaxReadinessReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fiscalYear = null,Object? score = null,Object? evaluatedExpenseCount = null,Object? isEmpty = null,Object? missingReceipts = null,Object? missingProviderInfo = null,Object? pendingRecurring = null,Object? duplicateGroups = null,}) {
  return _then(_self.copyWith(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,evaluatedExpenseCount: null == evaluatedExpenseCount ? _self.evaluatedExpenseCount : evaluatedExpenseCount // ignore: cast_nullable_to_non_nullable
as int,isEmpty: null == isEmpty ? _self.isEmpty : isEmpty // ignore: cast_nullable_to_non_nullable
as bool,missingReceipts: null == missingReceipts ? _self.missingReceipts : missingReceipts // ignore: cast_nullable_to_non_nullable
as List<MissingReceiptIssue>,missingProviderInfo: null == missingProviderInfo ? _self.missingProviderInfo : missingProviderInfo // ignore: cast_nullable_to_non_nullable
as List<MissingProviderInfoIssue>,pendingRecurring: null == pendingRecurring ? _self.pendingRecurring : pendingRecurring // ignore: cast_nullable_to_non_nullable
as List<PendingRecurringIssue>,duplicateGroups: null == duplicateGroups ? _self.duplicateGroups : duplicateGroups // ignore: cast_nullable_to_non_nullable
as List<DuplicateExpenseGroup>,
  ));
}

}


/// Adds pattern-matching-related methods to [TaxReadinessReport].
extension TaxReadinessReportPatterns on TaxReadinessReport {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaxReadinessReport value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaxReadinessReport() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaxReadinessReport value)  $default,){
final _that = this;
switch (_that) {
case _TaxReadinessReport():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaxReadinessReport value)?  $default,){
final _that = this;
switch (_that) {
case _TaxReadinessReport() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int fiscalYear,  int score,  int evaluatedExpenseCount,  bool isEmpty,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaxReadinessReport() when $default != null:
return $default(_that.fiscalYear,_that.score,_that.evaluatedExpenseCount,_that.isEmpty,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int fiscalYear,  int score,  int evaluatedExpenseCount,  bool isEmpty,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)  $default,) {final _that = this;
switch (_that) {
case _TaxReadinessReport():
return $default(_that.fiscalYear,_that.score,_that.evaluatedExpenseCount,_that.isEmpty,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int fiscalYear,  int score,  int evaluatedExpenseCount,  bool isEmpty,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)?  $default,) {final _that = this;
switch (_that) {
case _TaxReadinessReport() when $default != null:
return $default(_that.fiscalYear,_that.score,_that.evaluatedExpenseCount,_that.isEmpty,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
  return null;

}
}

}

/// @nodoc


class _TaxReadinessReport extends TaxReadinessReport {
  const _TaxReadinessReport({required this.fiscalYear, required this.score, required this.evaluatedExpenseCount, required this.isEmpty, final  List<MissingReceiptIssue> missingReceipts = const [], final  List<MissingProviderInfoIssue> missingProviderInfo = const [], final  List<PendingRecurringIssue> pendingRecurring = const [], final  List<DuplicateExpenseGroup> duplicateGroups = const []}): _missingReceipts = missingReceipts,_missingProviderInfo = missingProviderInfo,_pendingRecurring = pendingRecurring,_duplicateGroups = duplicateGroups,super._();
  

@override final  int fiscalYear;
@override final  int score;
@override final  int evaluatedExpenseCount;
@override final  bool isEmpty;
 final  List<MissingReceiptIssue> _missingReceipts;
@override@JsonKey() List<MissingReceiptIssue> get missingReceipts {
  if (_missingReceipts is EqualUnmodifiableListView) return _missingReceipts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_missingReceipts);
}

 final  List<MissingProviderInfoIssue> _missingProviderInfo;
@override@JsonKey() List<MissingProviderInfoIssue> get missingProviderInfo {
  if (_missingProviderInfo is EqualUnmodifiableListView) return _missingProviderInfo;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_missingProviderInfo);
}

 final  List<PendingRecurringIssue> _pendingRecurring;
@override@JsonKey() List<PendingRecurringIssue> get pendingRecurring {
  if (_pendingRecurring is EqualUnmodifiableListView) return _pendingRecurring;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingRecurring);
}

 final  List<DuplicateExpenseGroup> _duplicateGroups;
@override@JsonKey() List<DuplicateExpenseGroup> get duplicateGroups {
  if (_duplicateGroups is EqualUnmodifiableListView) return _duplicateGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_duplicateGroups);
}


/// Create a copy of TaxReadinessReport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaxReadinessReportCopyWith<_TaxReadinessReport> get copyWith => __$TaxReadinessReportCopyWithImpl<_TaxReadinessReport>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaxReadinessReport&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&(identical(other.score, score) || other.score == score)&&(identical(other.evaluatedExpenseCount, evaluatedExpenseCount) || other.evaluatedExpenseCount == evaluatedExpenseCount)&&(identical(other.isEmpty, isEmpty) || other.isEmpty == isEmpty)&&const DeepCollectionEquality().equals(other._missingReceipts, _missingReceipts)&&const DeepCollectionEquality().equals(other._missingProviderInfo, _missingProviderInfo)&&const DeepCollectionEquality().equals(other._pendingRecurring, _pendingRecurring)&&const DeepCollectionEquality().equals(other._duplicateGroups, _duplicateGroups));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,score,evaluatedExpenseCount,isEmpty,const DeepCollectionEquality().hash(_missingReceipts),const DeepCollectionEquality().hash(_missingProviderInfo),const DeepCollectionEquality().hash(_pendingRecurring),const DeepCollectionEquality().hash(_duplicateGroups));

@override
String toString() {
  return 'TaxReadinessReport(fiscalYear: $fiscalYear, score: $score, evaluatedExpenseCount: $evaluatedExpenseCount, isEmpty: $isEmpty, missingReceipts: $missingReceipts, missingProviderInfo: $missingProviderInfo, pendingRecurring: $pendingRecurring, duplicateGroups: $duplicateGroups)';
}


}

/// @nodoc
abstract mixin class _$TaxReadinessReportCopyWith<$Res> implements $TaxReadinessReportCopyWith<$Res> {
  factory _$TaxReadinessReportCopyWith(_TaxReadinessReport value, $Res Function(_TaxReadinessReport) _then) = __$TaxReadinessReportCopyWithImpl;
@override @useResult
$Res call({
 int fiscalYear, int score, int evaluatedExpenseCount, bool isEmpty, List<MissingReceiptIssue> missingReceipts, List<MissingProviderInfoIssue> missingProviderInfo, List<PendingRecurringIssue> pendingRecurring, List<DuplicateExpenseGroup> duplicateGroups
});




}
/// @nodoc
class __$TaxReadinessReportCopyWithImpl<$Res>
    implements _$TaxReadinessReportCopyWith<$Res> {
  __$TaxReadinessReportCopyWithImpl(this._self, this._then);

  final _TaxReadinessReport _self;
  final $Res Function(_TaxReadinessReport) _then;

/// Create a copy of TaxReadinessReport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fiscalYear = null,Object? score = null,Object? evaluatedExpenseCount = null,Object? isEmpty = null,Object? missingReceipts = null,Object? missingProviderInfo = null,Object? pendingRecurring = null,Object? duplicateGroups = null,}) {
  return _then(_TaxReadinessReport(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,evaluatedExpenseCount: null == evaluatedExpenseCount ? _self.evaluatedExpenseCount : evaluatedExpenseCount // ignore: cast_nullable_to_non_nullable
as int,isEmpty: null == isEmpty ? _self.isEmpty : isEmpty // ignore: cast_nullable_to_non_nullable
as bool,missingReceipts: null == missingReceipts ? _self._missingReceipts : missingReceipts // ignore: cast_nullable_to_non_nullable
as List<MissingReceiptIssue>,missingProviderInfo: null == missingProviderInfo ? _self._missingProviderInfo : missingProviderInfo // ignore: cast_nullable_to_non_nullable
as List<MissingProviderInfoIssue>,pendingRecurring: null == pendingRecurring ? _self._pendingRecurring : pendingRecurring // ignore: cast_nullable_to_non_nullable
as List<PendingRecurringIssue>,duplicateGroups: null == duplicateGroups ? _self._duplicateGroups : duplicateGroups // ignore: cast_nullable_to_non_nullable
as List<DuplicateExpenseGroup>,
  ));
}


}

// dart format on
