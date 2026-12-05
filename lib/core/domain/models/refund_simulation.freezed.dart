// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'refund_simulation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RefundSimulation {

/// Gross annual income declared by the user (centavos).
 int get grossIncomeInCents;/// Total deductible amount applied in Modelo Completo (centavos).
 int get totalDeductibleInCents;/// Modelo Completo taxable base = max(0, gross - deductible) (centavos).
 int get taxableBaseInCents;/// Income tax calculated on gross income without any deductions (centavos).
 int get taxWithoutDeductionsInCents;/// Income tax owed under Modelo Completo (centavos).
 int get taxWithDeductionsInCents;/// Estimated savings under Modelo Completo = taxWithout - taxWith
/// (centavos).
 int get estimatedRefundInCents;/// Effective tax rate under Modelo Completo as a percentage (e.g. 11.15).
 double get effectiveRatePercent;/// Discount applied under Desconto Simplificado (centavos).
 int get simplifiedDiscountInCents;/// Configured Receita Federal annual ceiling for Desconto Simplificado
/// (centavos).
 int get simplifiedDiscountCapInCents;/// Desconto Simplificado taxable base = max(0, gross - simplifiedDiscount)
/// (centavos).
 int get simplifiedTaxableBaseInCents;/// Income tax owed under Desconto Simplificado (centavos).
 int get simplifiedTaxInCents;/// Estimated savings under Desconto Simplificado =
/// taxWithout - simplifiedTax (centavos).
 int get simplifiedEstimatedRefundInCents;/// Effective tax rate under Desconto Simplificado as a percentage.
 double get simplifiedEffectiveRatePercent;/// Recommended filing regime minimizing tax owed.
 TaxRegime get recommendedRegime;/// Non-negative tax savings difference between the two regimes (centavos).
 int get savingsDeltaInCents;/// Fiscal year originally requested for simulation.
 int get requestedFiscalYear;/// Effective fiscal year whose tax table was applied.
 int get effectiveFiscalYear;/// Whether parameters came from a nearest-year fallback.
 bool get isFallbackTaxTable;/// Whether the effective fiscal-year tax table is marked provisional.
 bool get isProvisionalTaxTable;
/// Create a copy of RefundSimulation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RefundSimulationCopyWith<RefundSimulation> get copyWith => _$RefundSimulationCopyWithImpl<RefundSimulation>(this as RefundSimulation, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RefundSimulation&&(identical(other.grossIncomeInCents, grossIncomeInCents) || other.grossIncomeInCents == grossIncomeInCents)&&(identical(other.totalDeductibleInCents, totalDeductibleInCents) || other.totalDeductibleInCents == totalDeductibleInCents)&&(identical(other.taxableBaseInCents, taxableBaseInCents) || other.taxableBaseInCents == taxableBaseInCents)&&(identical(other.taxWithoutDeductionsInCents, taxWithoutDeductionsInCents) || other.taxWithoutDeductionsInCents == taxWithoutDeductionsInCents)&&(identical(other.taxWithDeductionsInCents, taxWithDeductionsInCents) || other.taxWithDeductionsInCents == taxWithDeductionsInCents)&&(identical(other.estimatedRefundInCents, estimatedRefundInCents) || other.estimatedRefundInCents == estimatedRefundInCents)&&(identical(other.effectiveRatePercent, effectiveRatePercent) || other.effectiveRatePercent == effectiveRatePercent)&&(identical(other.simplifiedDiscountInCents, simplifiedDiscountInCents) || other.simplifiedDiscountInCents == simplifiedDiscountInCents)&&(identical(other.simplifiedDiscountCapInCents, simplifiedDiscountCapInCents) || other.simplifiedDiscountCapInCents == simplifiedDiscountCapInCents)&&(identical(other.simplifiedTaxableBaseInCents, simplifiedTaxableBaseInCents) || other.simplifiedTaxableBaseInCents == simplifiedTaxableBaseInCents)&&(identical(other.simplifiedTaxInCents, simplifiedTaxInCents) || other.simplifiedTaxInCents == simplifiedTaxInCents)&&(identical(other.simplifiedEstimatedRefundInCents, simplifiedEstimatedRefundInCents) || other.simplifiedEstimatedRefundInCents == simplifiedEstimatedRefundInCents)&&(identical(other.simplifiedEffectiveRatePercent, simplifiedEffectiveRatePercent) || other.simplifiedEffectiveRatePercent == simplifiedEffectiveRatePercent)&&(identical(other.recommendedRegime, recommendedRegime) || other.recommendedRegime == recommendedRegime)&&(identical(other.savingsDeltaInCents, savingsDeltaInCents) || other.savingsDeltaInCents == savingsDeltaInCents)&&(identical(other.requestedFiscalYear, requestedFiscalYear) || other.requestedFiscalYear == requestedFiscalYear)&&(identical(other.effectiveFiscalYear, effectiveFiscalYear) || other.effectiveFiscalYear == effectiveFiscalYear)&&(identical(other.isFallbackTaxTable, isFallbackTaxTable) || other.isFallbackTaxTable == isFallbackTaxTable)&&(identical(other.isProvisionalTaxTable, isProvisionalTaxTable) || other.isProvisionalTaxTable == isProvisionalTaxTable));
}


@override
int get hashCode => Object.hashAll([runtimeType,grossIncomeInCents,totalDeductibleInCents,taxableBaseInCents,taxWithoutDeductionsInCents,taxWithDeductionsInCents,estimatedRefundInCents,effectiveRatePercent,simplifiedDiscountInCents,simplifiedDiscountCapInCents,simplifiedTaxableBaseInCents,simplifiedTaxInCents,simplifiedEstimatedRefundInCents,simplifiedEffectiveRatePercent,recommendedRegime,savingsDeltaInCents,requestedFiscalYear,effectiveFiscalYear,isFallbackTaxTable,isProvisionalTaxTable]);

@override
String toString() {
  return 'RefundSimulation(grossIncomeInCents: $grossIncomeInCents, totalDeductibleInCents: $totalDeductibleInCents, taxableBaseInCents: $taxableBaseInCents, taxWithoutDeductionsInCents: $taxWithoutDeductionsInCents, taxWithDeductionsInCents: $taxWithDeductionsInCents, estimatedRefundInCents: $estimatedRefundInCents, effectiveRatePercent: $effectiveRatePercent, simplifiedDiscountInCents: $simplifiedDiscountInCents, simplifiedDiscountCapInCents: $simplifiedDiscountCapInCents, simplifiedTaxableBaseInCents: $simplifiedTaxableBaseInCents, simplifiedTaxInCents: $simplifiedTaxInCents, simplifiedEstimatedRefundInCents: $simplifiedEstimatedRefundInCents, simplifiedEffectiveRatePercent: $simplifiedEffectiveRatePercent, recommendedRegime: $recommendedRegime, savingsDeltaInCents: $savingsDeltaInCents, requestedFiscalYear: $requestedFiscalYear, effectiveFiscalYear: $effectiveFiscalYear, isFallbackTaxTable: $isFallbackTaxTable, isProvisionalTaxTable: $isProvisionalTaxTable)';
}


}

/// @nodoc
abstract mixin class $RefundSimulationCopyWith<$Res>  {
  factory $RefundSimulationCopyWith(RefundSimulation value, $Res Function(RefundSimulation) _then) = _$RefundSimulationCopyWithImpl;
@useResult
$Res call({
 int grossIncomeInCents, int totalDeductibleInCents, int taxableBaseInCents, int taxWithoutDeductionsInCents, int taxWithDeductionsInCents, int estimatedRefundInCents, double effectiveRatePercent, int simplifiedDiscountInCents, int simplifiedDiscountCapInCents, int simplifiedTaxableBaseInCents, int simplifiedTaxInCents, int simplifiedEstimatedRefundInCents, double simplifiedEffectiveRatePercent, TaxRegime recommendedRegime, int savingsDeltaInCents, int requestedFiscalYear, int effectiveFiscalYear, bool isFallbackTaxTable, bool isProvisionalTaxTable
});




}
/// @nodoc
class _$RefundSimulationCopyWithImpl<$Res>
    implements $RefundSimulationCopyWith<$Res> {
  _$RefundSimulationCopyWithImpl(this._self, this._then);

  final RefundSimulation _self;
  final $Res Function(RefundSimulation) _then;

/// Create a copy of RefundSimulation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? grossIncomeInCents = null,Object? totalDeductibleInCents = null,Object? taxableBaseInCents = null,Object? taxWithoutDeductionsInCents = null,Object? taxWithDeductionsInCents = null,Object? estimatedRefundInCents = null,Object? effectiveRatePercent = null,Object? simplifiedDiscountInCents = null,Object? simplifiedDiscountCapInCents = null,Object? simplifiedTaxableBaseInCents = null,Object? simplifiedTaxInCents = null,Object? simplifiedEstimatedRefundInCents = null,Object? simplifiedEffectiveRatePercent = null,Object? recommendedRegime = null,Object? savingsDeltaInCents = null,Object? requestedFiscalYear = null,Object? effectiveFiscalYear = null,Object? isFallbackTaxTable = null,Object? isProvisionalTaxTable = null,}) {
  return _then(_self.copyWith(
grossIncomeInCents: null == grossIncomeInCents ? _self.grossIncomeInCents : grossIncomeInCents // ignore: cast_nullable_to_non_nullable
as int,totalDeductibleInCents: null == totalDeductibleInCents ? _self.totalDeductibleInCents : totalDeductibleInCents // ignore: cast_nullable_to_non_nullable
as int,taxableBaseInCents: null == taxableBaseInCents ? _self.taxableBaseInCents : taxableBaseInCents // ignore: cast_nullable_to_non_nullable
as int,taxWithoutDeductionsInCents: null == taxWithoutDeductionsInCents ? _self.taxWithoutDeductionsInCents : taxWithoutDeductionsInCents // ignore: cast_nullable_to_non_nullable
as int,taxWithDeductionsInCents: null == taxWithDeductionsInCents ? _self.taxWithDeductionsInCents : taxWithDeductionsInCents // ignore: cast_nullable_to_non_nullable
as int,estimatedRefundInCents: null == estimatedRefundInCents ? _self.estimatedRefundInCents : estimatedRefundInCents // ignore: cast_nullable_to_non_nullable
as int,effectiveRatePercent: null == effectiveRatePercent ? _self.effectiveRatePercent : effectiveRatePercent // ignore: cast_nullable_to_non_nullable
as double,simplifiedDiscountInCents: null == simplifiedDiscountInCents ? _self.simplifiedDiscountInCents : simplifiedDiscountInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedDiscountCapInCents: null == simplifiedDiscountCapInCents ? _self.simplifiedDiscountCapInCents : simplifiedDiscountCapInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedTaxableBaseInCents: null == simplifiedTaxableBaseInCents ? _self.simplifiedTaxableBaseInCents : simplifiedTaxableBaseInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedTaxInCents: null == simplifiedTaxInCents ? _self.simplifiedTaxInCents : simplifiedTaxInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedEstimatedRefundInCents: null == simplifiedEstimatedRefundInCents ? _self.simplifiedEstimatedRefundInCents : simplifiedEstimatedRefundInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedEffectiveRatePercent: null == simplifiedEffectiveRatePercent ? _self.simplifiedEffectiveRatePercent : simplifiedEffectiveRatePercent // ignore: cast_nullable_to_non_nullable
as double,recommendedRegime: null == recommendedRegime ? _self.recommendedRegime : recommendedRegime // ignore: cast_nullable_to_non_nullable
as TaxRegime,savingsDeltaInCents: null == savingsDeltaInCents ? _self.savingsDeltaInCents : savingsDeltaInCents // ignore: cast_nullable_to_non_nullable
as int,requestedFiscalYear: null == requestedFiscalYear ? _self.requestedFiscalYear : requestedFiscalYear // ignore: cast_nullable_to_non_nullable
as int,effectiveFiscalYear: null == effectiveFiscalYear ? _self.effectiveFiscalYear : effectiveFiscalYear // ignore: cast_nullable_to_non_nullable
as int,isFallbackTaxTable: null == isFallbackTaxTable ? _self.isFallbackTaxTable : isFallbackTaxTable // ignore: cast_nullable_to_non_nullable
as bool,isProvisionalTaxTable: null == isProvisionalTaxTable ? _self.isProvisionalTaxTable : isProvisionalTaxTable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RefundSimulation].
extension RefundSimulationPatterns on RefundSimulation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RefundSimulation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RefundSimulation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RefundSimulation value)  $default,){
final _that = this;
switch (_that) {
case _RefundSimulation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RefundSimulation value)?  $default,){
final _that = this;
switch (_that) {
case _RefundSimulation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int grossIncomeInCents,  int totalDeductibleInCents,  int taxableBaseInCents,  int taxWithoutDeductionsInCents,  int taxWithDeductionsInCents,  int estimatedRefundInCents,  double effectiveRatePercent,  int simplifiedDiscountInCents,  int simplifiedDiscountCapInCents,  int simplifiedTaxableBaseInCents,  int simplifiedTaxInCents,  int simplifiedEstimatedRefundInCents,  double simplifiedEffectiveRatePercent,  TaxRegime recommendedRegime,  int savingsDeltaInCents,  int requestedFiscalYear,  int effectiveFiscalYear,  bool isFallbackTaxTable,  bool isProvisionalTaxTable)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RefundSimulation() when $default != null:
return $default(_that.grossIncomeInCents,_that.totalDeductibleInCents,_that.taxableBaseInCents,_that.taxWithoutDeductionsInCents,_that.taxWithDeductionsInCents,_that.estimatedRefundInCents,_that.effectiveRatePercent,_that.simplifiedDiscountInCents,_that.simplifiedDiscountCapInCents,_that.simplifiedTaxableBaseInCents,_that.simplifiedTaxInCents,_that.simplifiedEstimatedRefundInCents,_that.simplifiedEffectiveRatePercent,_that.recommendedRegime,_that.savingsDeltaInCents,_that.requestedFiscalYear,_that.effectiveFiscalYear,_that.isFallbackTaxTable,_that.isProvisionalTaxTable);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int grossIncomeInCents,  int totalDeductibleInCents,  int taxableBaseInCents,  int taxWithoutDeductionsInCents,  int taxWithDeductionsInCents,  int estimatedRefundInCents,  double effectiveRatePercent,  int simplifiedDiscountInCents,  int simplifiedDiscountCapInCents,  int simplifiedTaxableBaseInCents,  int simplifiedTaxInCents,  int simplifiedEstimatedRefundInCents,  double simplifiedEffectiveRatePercent,  TaxRegime recommendedRegime,  int savingsDeltaInCents,  int requestedFiscalYear,  int effectiveFiscalYear,  bool isFallbackTaxTable,  bool isProvisionalTaxTable)  $default,) {final _that = this;
switch (_that) {
case _RefundSimulation():
return $default(_that.grossIncomeInCents,_that.totalDeductibleInCents,_that.taxableBaseInCents,_that.taxWithoutDeductionsInCents,_that.taxWithDeductionsInCents,_that.estimatedRefundInCents,_that.effectiveRatePercent,_that.simplifiedDiscountInCents,_that.simplifiedDiscountCapInCents,_that.simplifiedTaxableBaseInCents,_that.simplifiedTaxInCents,_that.simplifiedEstimatedRefundInCents,_that.simplifiedEffectiveRatePercent,_that.recommendedRegime,_that.savingsDeltaInCents,_that.requestedFiscalYear,_that.effectiveFiscalYear,_that.isFallbackTaxTable,_that.isProvisionalTaxTable);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int grossIncomeInCents,  int totalDeductibleInCents,  int taxableBaseInCents,  int taxWithoutDeductionsInCents,  int taxWithDeductionsInCents,  int estimatedRefundInCents,  double effectiveRatePercent,  int simplifiedDiscountInCents,  int simplifiedDiscountCapInCents,  int simplifiedTaxableBaseInCents,  int simplifiedTaxInCents,  int simplifiedEstimatedRefundInCents,  double simplifiedEffectiveRatePercent,  TaxRegime recommendedRegime,  int savingsDeltaInCents,  int requestedFiscalYear,  int effectiveFiscalYear,  bool isFallbackTaxTable,  bool isProvisionalTaxTable)?  $default,) {final _that = this;
switch (_that) {
case _RefundSimulation() when $default != null:
return $default(_that.grossIncomeInCents,_that.totalDeductibleInCents,_that.taxableBaseInCents,_that.taxWithoutDeductionsInCents,_that.taxWithDeductionsInCents,_that.estimatedRefundInCents,_that.effectiveRatePercent,_that.simplifiedDiscountInCents,_that.simplifiedDiscountCapInCents,_that.simplifiedTaxableBaseInCents,_that.simplifiedTaxInCents,_that.simplifiedEstimatedRefundInCents,_that.simplifiedEffectiveRatePercent,_that.recommendedRegime,_that.savingsDeltaInCents,_that.requestedFiscalYear,_that.effectiveFiscalYear,_that.isFallbackTaxTable,_that.isProvisionalTaxTable);case _:
  return null;

}
}

}

/// @nodoc


class _RefundSimulation implements RefundSimulation {
  const _RefundSimulation({required this.grossIncomeInCents, required this.totalDeductibleInCents, required this.taxableBaseInCents, required this.taxWithoutDeductionsInCents, required this.taxWithDeductionsInCents, required this.estimatedRefundInCents, required this.effectiveRatePercent, required this.simplifiedDiscountInCents, required this.simplifiedDiscountCapInCents, required this.simplifiedTaxableBaseInCents, required this.simplifiedTaxInCents, required this.simplifiedEstimatedRefundInCents, required this.simplifiedEffectiveRatePercent, required this.recommendedRegime, required this.savingsDeltaInCents, required this.requestedFiscalYear, required this.effectiveFiscalYear, required this.isFallbackTaxTable, required this.isProvisionalTaxTable});
  

/// Gross annual income declared by the user (centavos).
@override final  int grossIncomeInCents;
/// Total deductible amount applied in Modelo Completo (centavos).
@override final  int totalDeductibleInCents;
/// Modelo Completo taxable base = max(0, gross - deductible) (centavos).
@override final  int taxableBaseInCents;
/// Income tax calculated on gross income without any deductions (centavos).
@override final  int taxWithoutDeductionsInCents;
/// Income tax owed under Modelo Completo (centavos).
@override final  int taxWithDeductionsInCents;
/// Estimated savings under Modelo Completo = taxWithout - taxWith
/// (centavos).
@override final  int estimatedRefundInCents;
/// Effective tax rate under Modelo Completo as a percentage (e.g. 11.15).
@override final  double effectiveRatePercent;
/// Discount applied under Desconto Simplificado (centavos).
@override final  int simplifiedDiscountInCents;
/// Configured Receita Federal annual ceiling for Desconto Simplificado
/// (centavos).
@override final  int simplifiedDiscountCapInCents;
/// Desconto Simplificado taxable base = max(0, gross - simplifiedDiscount)
/// (centavos).
@override final  int simplifiedTaxableBaseInCents;
/// Income tax owed under Desconto Simplificado (centavos).
@override final  int simplifiedTaxInCents;
/// Estimated savings under Desconto Simplificado =
/// taxWithout - simplifiedTax (centavos).
@override final  int simplifiedEstimatedRefundInCents;
/// Effective tax rate under Desconto Simplificado as a percentage.
@override final  double simplifiedEffectiveRatePercent;
/// Recommended filing regime minimizing tax owed.
@override final  TaxRegime recommendedRegime;
/// Non-negative tax savings difference between the two regimes (centavos).
@override final  int savingsDeltaInCents;
/// Fiscal year originally requested for simulation.
@override final  int requestedFiscalYear;
/// Effective fiscal year whose tax table was applied.
@override final  int effectiveFiscalYear;
/// Whether parameters came from a nearest-year fallback.
@override final  bool isFallbackTaxTable;
/// Whether the effective fiscal-year tax table is marked provisional.
@override final  bool isProvisionalTaxTable;

/// Create a copy of RefundSimulation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RefundSimulationCopyWith<_RefundSimulation> get copyWith => __$RefundSimulationCopyWithImpl<_RefundSimulation>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RefundSimulation&&(identical(other.grossIncomeInCents, grossIncomeInCents) || other.grossIncomeInCents == grossIncomeInCents)&&(identical(other.totalDeductibleInCents, totalDeductibleInCents) || other.totalDeductibleInCents == totalDeductibleInCents)&&(identical(other.taxableBaseInCents, taxableBaseInCents) || other.taxableBaseInCents == taxableBaseInCents)&&(identical(other.taxWithoutDeductionsInCents, taxWithoutDeductionsInCents) || other.taxWithoutDeductionsInCents == taxWithoutDeductionsInCents)&&(identical(other.taxWithDeductionsInCents, taxWithDeductionsInCents) || other.taxWithDeductionsInCents == taxWithDeductionsInCents)&&(identical(other.estimatedRefundInCents, estimatedRefundInCents) || other.estimatedRefundInCents == estimatedRefundInCents)&&(identical(other.effectiveRatePercent, effectiveRatePercent) || other.effectiveRatePercent == effectiveRatePercent)&&(identical(other.simplifiedDiscountInCents, simplifiedDiscountInCents) || other.simplifiedDiscountInCents == simplifiedDiscountInCents)&&(identical(other.simplifiedDiscountCapInCents, simplifiedDiscountCapInCents) || other.simplifiedDiscountCapInCents == simplifiedDiscountCapInCents)&&(identical(other.simplifiedTaxableBaseInCents, simplifiedTaxableBaseInCents) || other.simplifiedTaxableBaseInCents == simplifiedTaxableBaseInCents)&&(identical(other.simplifiedTaxInCents, simplifiedTaxInCents) || other.simplifiedTaxInCents == simplifiedTaxInCents)&&(identical(other.simplifiedEstimatedRefundInCents, simplifiedEstimatedRefundInCents) || other.simplifiedEstimatedRefundInCents == simplifiedEstimatedRefundInCents)&&(identical(other.simplifiedEffectiveRatePercent, simplifiedEffectiveRatePercent) || other.simplifiedEffectiveRatePercent == simplifiedEffectiveRatePercent)&&(identical(other.recommendedRegime, recommendedRegime) || other.recommendedRegime == recommendedRegime)&&(identical(other.savingsDeltaInCents, savingsDeltaInCents) || other.savingsDeltaInCents == savingsDeltaInCents)&&(identical(other.requestedFiscalYear, requestedFiscalYear) || other.requestedFiscalYear == requestedFiscalYear)&&(identical(other.effectiveFiscalYear, effectiveFiscalYear) || other.effectiveFiscalYear == effectiveFiscalYear)&&(identical(other.isFallbackTaxTable, isFallbackTaxTable) || other.isFallbackTaxTable == isFallbackTaxTable)&&(identical(other.isProvisionalTaxTable, isProvisionalTaxTable) || other.isProvisionalTaxTable == isProvisionalTaxTable));
}


@override
int get hashCode => Object.hashAll([runtimeType,grossIncomeInCents,totalDeductibleInCents,taxableBaseInCents,taxWithoutDeductionsInCents,taxWithDeductionsInCents,estimatedRefundInCents,effectiveRatePercent,simplifiedDiscountInCents,simplifiedDiscountCapInCents,simplifiedTaxableBaseInCents,simplifiedTaxInCents,simplifiedEstimatedRefundInCents,simplifiedEffectiveRatePercent,recommendedRegime,savingsDeltaInCents,requestedFiscalYear,effectiveFiscalYear,isFallbackTaxTable,isProvisionalTaxTable]);

@override
String toString() {
  return 'RefundSimulation(grossIncomeInCents: $grossIncomeInCents, totalDeductibleInCents: $totalDeductibleInCents, taxableBaseInCents: $taxableBaseInCents, taxWithoutDeductionsInCents: $taxWithoutDeductionsInCents, taxWithDeductionsInCents: $taxWithDeductionsInCents, estimatedRefundInCents: $estimatedRefundInCents, effectiveRatePercent: $effectiveRatePercent, simplifiedDiscountInCents: $simplifiedDiscountInCents, simplifiedDiscountCapInCents: $simplifiedDiscountCapInCents, simplifiedTaxableBaseInCents: $simplifiedTaxableBaseInCents, simplifiedTaxInCents: $simplifiedTaxInCents, simplifiedEstimatedRefundInCents: $simplifiedEstimatedRefundInCents, simplifiedEffectiveRatePercent: $simplifiedEffectiveRatePercent, recommendedRegime: $recommendedRegime, savingsDeltaInCents: $savingsDeltaInCents, requestedFiscalYear: $requestedFiscalYear, effectiveFiscalYear: $effectiveFiscalYear, isFallbackTaxTable: $isFallbackTaxTable, isProvisionalTaxTable: $isProvisionalTaxTable)';
}


}

/// @nodoc
abstract mixin class _$RefundSimulationCopyWith<$Res> implements $RefundSimulationCopyWith<$Res> {
  factory _$RefundSimulationCopyWith(_RefundSimulation value, $Res Function(_RefundSimulation) _then) = __$RefundSimulationCopyWithImpl;
@override @useResult
$Res call({
 int grossIncomeInCents, int totalDeductibleInCents, int taxableBaseInCents, int taxWithoutDeductionsInCents, int taxWithDeductionsInCents, int estimatedRefundInCents, double effectiveRatePercent, int simplifiedDiscountInCents, int simplifiedDiscountCapInCents, int simplifiedTaxableBaseInCents, int simplifiedTaxInCents, int simplifiedEstimatedRefundInCents, double simplifiedEffectiveRatePercent, TaxRegime recommendedRegime, int savingsDeltaInCents, int requestedFiscalYear, int effectiveFiscalYear, bool isFallbackTaxTable, bool isProvisionalTaxTable
});




}
/// @nodoc
class __$RefundSimulationCopyWithImpl<$Res>
    implements _$RefundSimulationCopyWith<$Res> {
  __$RefundSimulationCopyWithImpl(this._self, this._then);

  final _RefundSimulation _self;
  final $Res Function(_RefundSimulation) _then;

/// Create a copy of RefundSimulation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? grossIncomeInCents = null,Object? totalDeductibleInCents = null,Object? taxableBaseInCents = null,Object? taxWithoutDeductionsInCents = null,Object? taxWithDeductionsInCents = null,Object? estimatedRefundInCents = null,Object? effectiveRatePercent = null,Object? simplifiedDiscountInCents = null,Object? simplifiedDiscountCapInCents = null,Object? simplifiedTaxableBaseInCents = null,Object? simplifiedTaxInCents = null,Object? simplifiedEstimatedRefundInCents = null,Object? simplifiedEffectiveRatePercent = null,Object? recommendedRegime = null,Object? savingsDeltaInCents = null,Object? requestedFiscalYear = null,Object? effectiveFiscalYear = null,Object? isFallbackTaxTable = null,Object? isProvisionalTaxTable = null,}) {
  return _then(_RefundSimulation(
grossIncomeInCents: null == grossIncomeInCents ? _self.grossIncomeInCents : grossIncomeInCents // ignore: cast_nullable_to_non_nullable
as int,totalDeductibleInCents: null == totalDeductibleInCents ? _self.totalDeductibleInCents : totalDeductibleInCents // ignore: cast_nullable_to_non_nullable
as int,taxableBaseInCents: null == taxableBaseInCents ? _self.taxableBaseInCents : taxableBaseInCents // ignore: cast_nullable_to_non_nullable
as int,taxWithoutDeductionsInCents: null == taxWithoutDeductionsInCents ? _self.taxWithoutDeductionsInCents : taxWithoutDeductionsInCents // ignore: cast_nullable_to_non_nullable
as int,taxWithDeductionsInCents: null == taxWithDeductionsInCents ? _self.taxWithDeductionsInCents : taxWithDeductionsInCents // ignore: cast_nullable_to_non_nullable
as int,estimatedRefundInCents: null == estimatedRefundInCents ? _self.estimatedRefundInCents : estimatedRefundInCents // ignore: cast_nullable_to_non_nullable
as int,effectiveRatePercent: null == effectiveRatePercent ? _self.effectiveRatePercent : effectiveRatePercent // ignore: cast_nullable_to_non_nullable
as double,simplifiedDiscountInCents: null == simplifiedDiscountInCents ? _self.simplifiedDiscountInCents : simplifiedDiscountInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedDiscountCapInCents: null == simplifiedDiscountCapInCents ? _self.simplifiedDiscountCapInCents : simplifiedDiscountCapInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedTaxableBaseInCents: null == simplifiedTaxableBaseInCents ? _self.simplifiedTaxableBaseInCents : simplifiedTaxableBaseInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedTaxInCents: null == simplifiedTaxInCents ? _self.simplifiedTaxInCents : simplifiedTaxInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedEstimatedRefundInCents: null == simplifiedEstimatedRefundInCents ? _self.simplifiedEstimatedRefundInCents : simplifiedEstimatedRefundInCents // ignore: cast_nullable_to_non_nullable
as int,simplifiedEffectiveRatePercent: null == simplifiedEffectiveRatePercent ? _self.simplifiedEffectiveRatePercent : simplifiedEffectiveRatePercent // ignore: cast_nullable_to_non_nullable
as double,recommendedRegime: null == recommendedRegime ? _self.recommendedRegime : recommendedRegime // ignore: cast_nullable_to_non_nullable
as TaxRegime,savingsDeltaInCents: null == savingsDeltaInCents ? _self.savingsDeltaInCents : savingsDeltaInCents // ignore: cast_nullable_to_non_nullable
as int,requestedFiscalYear: null == requestedFiscalYear ? _self.requestedFiscalYear : requestedFiscalYear // ignore: cast_nullable_to_non_nullable
as int,effectiveFiscalYear: null == effectiveFiscalYear ? _self.effectiveFiscalYear : effectiveFiscalYear // ignore: cast_nullable_to_non_nullable
as int,isFallbackTaxTable: null == isFallbackTaxTable ? _self.isFallbackTaxTable : isFallbackTaxTable // ignore: cast_nullable_to_non_nullable
as bool,isProvisionalTaxTable: null == isProvisionalTaxTable ? _self.isProvisionalTaxTable : isProvisionalTaxTable // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
