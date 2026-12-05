// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'expense.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Expense {

 String get id; DateTime get date; DeductionCategory get category; int get amountInCents; String get description; DateTime get createdAt; ExpenseOrigem get origem; String? get receiptPath; String? get beneficiario; String? get cnpj; String? get dependentId; DateTime? get updatedAt; DateTime? get deletedAt;
/// Create a copy of Expense
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExpenseCopyWith<Expense> get copyWith => _$ExpenseCopyWithImpl<Expense>(this as Expense, _$identity);

  /// Serializes this Expense to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Expense&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.category, category) || other.category == category)&&(identical(other.amountInCents, amountInCents) || other.amountInCents == amountInCents)&&(identical(other.description, description) || other.description == description)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.origem, origem) || other.origem == origem)&&(identical(other.receiptPath, receiptPath) || other.receiptPath == receiptPath)&&(identical(other.beneficiario, beneficiario) || other.beneficiario == beneficiario)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.dependentId, dependentId) || other.dependentId == dependentId)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,category,amountInCents,description,createdAt,origem,receiptPath,beneficiario,cnpj,dependentId,updatedAt,deletedAt);

@override
String toString() {
  return 'Expense(id: $id, date: $date, category: $category, amountInCents: $amountInCents, description: $description, createdAt: $createdAt, origem: $origem, receiptPath: $receiptPath, beneficiario: $beneficiario, cnpj: $cnpj, dependentId: $dependentId, updatedAt: $updatedAt, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class $ExpenseCopyWith<$Res>  {
  factory $ExpenseCopyWith(Expense value, $Res Function(Expense) _then) = _$ExpenseCopyWithImpl;
@useResult
$Res call({
 String id, DateTime date, DeductionCategory category, int amountInCents, String description, DateTime createdAt, ExpenseOrigem origem, String? receiptPath, String? beneficiario, String? cnpj, String? dependentId, DateTime? updatedAt, DateTime? deletedAt
});




}
/// @nodoc
class _$ExpenseCopyWithImpl<$Res>
    implements $ExpenseCopyWith<$Res> {
  _$ExpenseCopyWithImpl(this._self, this._then);

  final Expense _self;
  final $Res Function(Expense) _then;

/// Create a copy of Expense
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? category = null,Object? amountInCents = null,Object? description = null,Object? createdAt = null,Object? origem = null,Object? receiptPath = freezed,Object? beneficiario = freezed,Object? cnpj = freezed,Object? dependentId = freezed,Object? updatedAt = freezed,Object? deletedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as DeductionCategory,amountInCents: null == amountInCents ? _self.amountInCents : amountInCents // ignore: cast_nullable_to_non_nullable
as int,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,origem: null == origem ? _self.origem : origem // ignore: cast_nullable_to_non_nullable
as ExpenseOrigem,receiptPath: freezed == receiptPath ? _self.receiptPath : receiptPath // ignore: cast_nullable_to_non_nullable
as String?,beneficiario: freezed == beneficiario ? _self.beneficiario : beneficiario // ignore: cast_nullable_to_non_nullable
as String?,cnpj: freezed == cnpj ? _self.cnpj : cnpj // ignore: cast_nullable_to_non_nullable
as String?,dependentId: freezed == dependentId ? _self.dependentId : dependentId // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Expense].
extension ExpensePatterns on Expense {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Expense value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Expense() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Expense value)  $default,){
final _that = this;
switch (_that) {
case _Expense():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Expense value)?  $default,){
final _that = this;
switch (_that) {
case _Expense() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime date,  DeductionCategory category,  int amountInCents,  String description,  DateTime createdAt,  ExpenseOrigem origem,  String? receiptPath,  String? beneficiario,  String? cnpj,  String? dependentId,  DateTime? updatedAt,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Expense() when $default != null:
return $default(_that.id,_that.date,_that.category,_that.amountInCents,_that.description,_that.createdAt,_that.origem,_that.receiptPath,_that.beneficiario,_that.cnpj,_that.dependentId,_that.updatedAt,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime date,  DeductionCategory category,  int amountInCents,  String description,  DateTime createdAt,  ExpenseOrigem origem,  String? receiptPath,  String? beneficiario,  String? cnpj,  String? dependentId,  DateTime? updatedAt,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _Expense():
return $default(_that.id,_that.date,_that.category,_that.amountInCents,_that.description,_that.createdAt,_that.origem,_that.receiptPath,_that.beneficiario,_that.cnpj,_that.dependentId,_that.updatedAt,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime date,  DeductionCategory category,  int amountInCents,  String description,  DateTime createdAt,  ExpenseOrigem origem,  String? receiptPath,  String? beneficiario,  String? cnpj,  String? dependentId,  DateTime? updatedAt,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _Expense() when $default != null:
return $default(_that.id,_that.date,_that.category,_that.amountInCents,_that.description,_that.createdAt,_that.origem,_that.receiptPath,_that.beneficiario,_that.cnpj,_that.dependentId,_that.updatedAt,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Expense implements Expense {
  const _Expense({required this.id, required this.date, required this.category, required this.amountInCents, required this.description, required this.createdAt, required this.origem, this.receiptPath, this.beneficiario, this.cnpj, this.dependentId, this.updatedAt, this.deletedAt});
  factory _Expense.fromJson(Map<String, dynamic> json) => _$ExpenseFromJson(json);

@override final  String id;
@override final  DateTime date;
@override final  DeductionCategory category;
@override final  int amountInCents;
@override final  String description;
@override final  DateTime createdAt;
@override final  ExpenseOrigem origem;
@override final  String? receiptPath;
@override final  String? beneficiario;
@override final  String? cnpj;
@override final  String? dependentId;
@override final  DateTime? updatedAt;
@override final  DateTime? deletedAt;

/// Create a copy of Expense
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExpenseCopyWith<_Expense> get copyWith => __$ExpenseCopyWithImpl<_Expense>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExpenseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Expense&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.category, category) || other.category == category)&&(identical(other.amountInCents, amountInCents) || other.amountInCents == amountInCents)&&(identical(other.description, description) || other.description == description)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.origem, origem) || other.origem == origem)&&(identical(other.receiptPath, receiptPath) || other.receiptPath == receiptPath)&&(identical(other.beneficiario, beneficiario) || other.beneficiario == beneficiario)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.dependentId, dependentId) || other.dependentId == dependentId)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,date,category,amountInCents,description,createdAt,origem,receiptPath,beneficiario,cnpj,dependentId,updatedAt,deletedAt);

@override
String toString() {
  return 'Expense(id: $id, date: $date, category: $category, amountInCents: $amountInCents, description: $description, createdAt: $createdAt, origem: $origem, receiptPath: $receiptPath, beneficiario: $beneficiario, cnpj: $cnpj, dependentId: $dependentId, updatedAt: $updatedAt, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$ExpenseCopyWith<$Res> implements $ExpenseCopyWith<$Res> {
  factory _$ExpenseCopyWith(_Expense value, $Res Function(_Expense) _then) = __$ExpenseCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime date, DeductionCategory category, int amountInCents, String description, DateTime createdAt, ExpenseOrigem origem, String? receiptPath, String? beneficiario, String? cnpj, String? dependentId, DateTime? updatedAt, DateTime? deletedAt
});




}
/// @nodoc
class __$ExpenseCopyWithImpl<$Res>
    implements _$ExpenseCopyWith<$Res> {
  __$ExpenseCopyWithImpl(this._self, this._then);

  final _Expense _self;
  final $Res Function(_Expense) _then;

/// Create a copy of Expense
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? category = null,Object? amountInCents = null,Object? description = null,Object? createdAt = null,Object? origem = null,Object? receiptPath = freezed,Object? beneficiario = freezed,Object? cnpj = freezed,Object? dependentId = freezed,Object? updatedAt = freezed,Object? deletedAt = freezed,}) {
  return _then(_Expense(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as DeductionCategory,amountInCents: null == amountInCents ? _self.amountInCents : amountInCents // ignore: cast_nullable_to_non_nullable
as int,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,origem: null == origem ? _self.origem : origem // ignore: cast_nullable_to_non_nullable
as ExpenseOrigem,receiptPath: freezed == receiptPath ? _self.receiptPath : receiptPath // ignore: cast_nullable_to_non_nullable
as String?,beneficiario: freezed == beneficiario ? _self.beneficiario : beneficiario // ignore: cast_nullable_to_non_nullable
as String?,cnpj: freezed == cnpj ? _self.cnpj : cnpj // ignore: cast_nullable_to_non_nullable
as String?,dependentId: freezed == dependentId ? _self.dependentId : dependentId // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
