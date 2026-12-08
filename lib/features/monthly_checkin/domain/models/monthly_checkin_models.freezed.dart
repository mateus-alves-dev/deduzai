// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'monthly_checkin_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MonthCheckinReport {

 int get year; int get month; MonthCheckinStatus get status; int get expenseCount; int get totalAmountInCents; int get withReceiptCount; MonthlyCheckinOutcome? get outcome; DateTime? get completedAt; List<MissingReceiptIssue> get missingReceipts; List<MissingProviderInfoIssue> get missingProviderInfo; List<PendingRecurringIssue> get pendingRecurring; List<DuplicateExpenseGroup> get duplicateGroups;
/// Create a copy of MonthCheckinReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MonthCheckinReportCopyWith<MonthCheckinReport> get copyWith => _$MonthCheckinReportCopyWithImpl<MonthCheckinReport>(this as MonthCheckinReport, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MonthCheckinReport&&(identical(other.year, year) || other.year == year)&&(identical(other.month, month) || other.month == month)&&(identical(other.status, status) || other.status == status)&&(identical(other.expenseCount, expenseCount) || other.expenseCount == expenseCount)&&(identical(other.totalAmountInCents, totalAmountInCents) || other.totalAmountInCents == totalAmountInCents)&&(identical(other.withReceiptCount, withReceiptCount) || other.withReceiptCount == withReceiptCount)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&const DeepCollectionEquality().equals(other.missingReceipts, missingReceipts)&&const DeepCollectionEquality().equals(other.missingProviderInfo, missingProviderInfo)&&const DeepCollectionEquality().equals(other.pendingRecurring, pendingRecurring)&&const DeepCollectionEquality().equals(other.duplicateGroups, duplicateGroups));
}


@override
int get hashCode => Object.hash(runtimeType,year,month,status,expenseCount,totalAmountInCents,withReceiptCount,outcome,completedAt,const DeepCollectionEquality().hash(missingReceipts),const DeepCollectionEquality().hash(missingProviderInfo),const DeepCollectionEquality().hash(pendingRecurring),const DeepCollectionEquality().hash(duplicateGroups));

@override
String toString() {
  return 'MonthCheckinReport(year: $year, month: $month, status: $status, expenseCount: $expenseCount, totalAmountInCents: $totalAmountInCents, withReceiptCount: $withReceiptCount, outcome: $outcome, completedAt: $completedAt, missingReceipts: $missingReceipts, missingProviderInfo: $missingProviderInfo, pendingRecurring: $pendingRecurring, duplicateGroups: $duplicateGroups)';
}


}

/// @nodoc
abstract mixin class $MonthCheckinReportCopyWith<$Res>  {
  factory $MonthCheckinReportCopyWith(MonthCheckinReport value, $Res Function(MonthCheckinReport) _then) = _$MonthCheckinReportCopyWithImpl;
@useResult
$Res call({
 int year, int month, MonthCheckinStatus status, int expenseCount, int totalAmountInCents, int withReceiptCount, MonthlyCheckinOutcome? outcome, DateTime? completedAt, List<MissingReceiptIssue> missingReceipts, List<MissingProviderInfoIssue> missingProviderInfo, List<PendingRecurringIssue> pendingRecurring, List<DuplicateExpenseGroup> duplicateGroups
});




}
/// @nodoc
class _$MonthCheckinReportCopyWithImpl<$Res>
    implements $MonthCheckinReportCopyWith<$Res> {
  _$MonthCheckinReportCopyWithImpl(this._self, this._then);

  final MonthCheckinReport _self;
  final $Res Function(MonthCheckinReport) _then;

/// Create a copy of MonthCheckinReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? year = null,Object? month = null,Object? status = null,Object? expenseCount = null,Object? totalAmountInCents = null,Object? withReceiptCount = null,Object? outcome = freezed,Object? completedAt = freezed,Object? missingReceipts = null,Object? missingProviderInfo = null,Object? pendingRecurring = null,Object? duplicateGroups = null,}) {
  return _then(_self.copyWith(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MonthCheckinStatus,expenseCount: null == expenseCount ? _self.expenseCount : expenseCount // ignore: cast_nullable_to_non_nullable
as int,totalAmountInCents: null == totalAmountInCents ? _self.totalAmountInCents : totalAmountInCents // ignore: cast_nullable_to_non_nullable
as int,withReceiptCount: null == withReceiptCount ? _self.withReceiptCount : withReceiptCount // ignore: cast_nullable_to_non_nullable
as int,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MonthlyCheckinOutcome?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,missingReceipts: null == missingReceipts ? _self.missingReceipts : missingReceipts // ignore: cast_nullable_to_non_nullable
as List<MissingReceiptIssue>,missingProviderInfo: null == missingProviderInfo ? _self.missingProviderInfo : missingProviderInfo // ignore: cast_nullable_to_non_nullable
as List<MissingProviderInfoIssue>,pendingRecurring: null == pendingRecurring ? _self.pendingRecurring : pendingRecurring // ignore: cast_nullable_to_non_nullable
as List<PendingRecurringIssue>,duplicateGroups: null == duplicateGroups ? _self.duplicateGroups : duplicateGroups // ignore: cast_nullable_to_non_nullable
as List<DuplicateExpenseGroup>,
  ));
}

}


/// Adds pattern-matching-related methods to [MonthCheckinReport].
extension MonthCheckinReportPatterns on MonthCheckinReport {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MonthCheckinReport value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MonthCheckinReport() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MonthCheckinReport value)  $default,){
final _that = this;
switch (_that) {
case _MonthCheckinReport():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MonthCheckinReport value)?  $default,){
final _that = this;
switch (_that) {
case _MonthCheckinReport() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int year,  int month,  MonthCheckinStatus status,  int expenseCount,  int totalAmountInCents,  int withReceiptCount,  MonthlyCheckinOutcome? outcome,  DateTime? completedAt,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MonthCheckinReport() when $default != null:
return $default(_that.year,_that.month,_that.status,_that.expenseCount,_that.totalAmountInCents,_that.withReceiptCount,_that.outcome,_that.completedAt,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int year,  int month,  MonthCheckinStatus status,  int expenseCount,  int totalAmountInCents,  int withReceiptCount,  MonthlyCheckinOutcome? outcome,  DateTime? completedAt,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)  $default,) {final _that = this;
switch (_that) {
case _MonthCheckinReport():
return $default(_that.year,_that.month,_that.status,_that.expenseCount,_that.totalAmountInCents,_that.withReceiptCount,_that.outcome,_that.completedAt,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int year,  int month,  MonthCheckinStatus status,  int expenseCount,  int totalAmountInCents,  int withReceiptCount,  MonthlyCheckinOutcome? outcome,  DateTime? completedAt,  List<MissingReceiptIssue> missingReceipts,  List<MissingProviderInfoIssue> missingProviderInfo,  List<PendingRecurringIssue> pendingRecurring,  List<DuplicateExpenseGroup> duplicateGroups)?  $default,) {final _that = this;
switch (_that) {
case _MonthCheckinReport() when $default != null:
return $default(_that.year,_that.month,_that.status,_that.expenseCount,_that.totalAmountInCents,_that.withReceiptCount,_that.outcome,_that.completedAt,_that.missingReceipts,_that.missingProviderInfo,_that.pendingRecurring,_that.duplicateGroups);case _:
  return null;

}
}

}

/// @nodoc


class _MonthCheckinReport extends MonthCheckinReport {
  const _MonthCheckinReport({required this.year, required this.month, required this.status, required this.expenseCount, required this.totalAmountInCents, required this.withReceiptCount, this.outcome, this.completedAt, final  List<MissingReceiptIssue> missingReceipts = const [], final  List<MissingProviderInfoIssue> missingProviderInfo = const [], final  List<PendingRecurringIssue> pendingRecurring = const [], final  List<DuplicateExpenseGroup> duplicateGroups = const []}): _missingReceipts = missingReceipts,_missingProviderInfo = missingProviderInfo,_pendingRecurring = pendingRecurring,_duplicateGroups = duplicateGroups,super._();
  

@override final  int year;
@override final  int month;
@override final  MonthCheckinStatus status;
@override final  int expenseCount;
@override final  int totalAmountInCents;
@override final  int withReceiptCount;
@override final  MonthlyCheckinOutcome? outcome;
@override final  DateTime? completedAt;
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


/// Create a copy of MonthCheckinReport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MonthCheckinReportCopyWith<_MonthCheckinReport> get copyWith => __$MonthCheckinReportCopyWithImpl<_MonthCheckinReport>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MonthCheckinReport&&(identical(other.year, year) || other.year == year)&&(identical(other.month, month) || other.month == month)&&(identical(other.status, status) || other.status == status)&&(identical(other.expenseCount, expenseCount) || other.expenseCount == expenseCount)&&(identical(other.totalAmountInCents, totalAmountInCents) || other.totalAmountInCents == totalAmountInCents)&&(identical(other.withReceiptCount, withReceiptCount) || other.withReceiptCount == withReceiptCount)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&const DeepCollectionEquality().equals(other._missingReceipts, _missingReceipts)&&const DeepCollectionEquality().equals(other._missingProviderInfo, _missingProviderInfo)&&const DeepCollectionEquality().equals(other._pendingRecurring, _pendingRecurring)&&const DeepCollectionEquality().equals(other._duplicateGroups, _duplicateGroups));
}


@override
int get hashCode => Object.hash(runtimeType,year,month,status,expenseCount,totalAmountInCents,withReceiptCount,outcome,completedAt,const DeepCollectionEquality().hash(_missingReceipts),const DeepCollectionEquality().hash(_missingProviderInfo),const DeepCollectionEquality().hash(_pendingRecurring),const DeepCollectionEquality().hash(_duplicateGroups));

@override
String toString() {
  return 'MonthCheckinReport(year: $year, month: $month, status: $status, expenseCount: $expenseCount, totalAmountInCents: $totalAmountInCents, withReceiptCount: $withReceiptCount, outcome: $outcome, completedAt: $completedAt, missingReceipts: $missingReceipts, missingProviderInfo: $missingProviderInfo, pendingRecurring: $pendingRecurring, duplicateGroups: $duplicateGroups)';
}


}

/// @nodoc
abstract mixin class _$MonthCheckinReportCopyWith<$Res> implements $MonthCheckinReportCopyWith<$Res> {
  factory _$MonthCheckinReportCopyWith(_MonthCheckinReport value, $Res Function(_MonthCheckinReport) _then) = __$MonthCheckinReportCopyWithImpl;
@override @useResult
$Res call({
 int year, int month, MonthCheckinStatus status, int expenseCount, int totalAmountInCents, int withReceiptCount, MonthlyCheckinOutcome? outcome, DateTime? completedAt, List<MissingReceiptIssue> missingReceipts, List<MissingProviderInfoIssue> missingProviderInfo, List<PendingRecurringIssue> pendingRecurring, List<DuplicateExpenseGroup> duplicateGroups
});




}
/// @nodoc
class __$MonthCheckinReportCopyWithImpl<$Res>
    implements _$MonthCheckinReportCopyWith<$Res> {
  __$MonthCheckinReportCopyWithImpl(this._self, this._then);

  final _MonthCheckinReport _self;
  final $Res Function(_MonthCheckinReport) _then;

/// Create a copy of MonthCheckinReport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? year = null,Object? month = null,Object? status = null,Object? expenseCount = null,Object? totalAmountInCents = null,Object? withReceiptCount = null,Object? outcome = freezed,Object? completedAt = freezed,Object? missingReceipts = null,Object? missingProviderInfo = null,Object? pendingRecurring = null,Object? duplicateGroups = null,}) {
  return _then(_MonthCheckinReport(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,month: null == month ? _self.month : month // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MonthCheckinStatus,expenseCount: null == expenseCount ? _self.expenseCount : expenseCount // ignore: cast_nullable_to_non_nullable
as int,totalAmountInCents: null == totalAmountInCents ? _self.totalAmountInCents : totalAmountInCents // ignore: cast_nullable_to_non_nullable
as int,withReceiptCount: null == withReceiptCount ? _self.withReceiptCount : withReceiptCount // ignore: cast_nullable_to_non_nullable
as int,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MonthlyCheckinOutcome?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,missingReceipts: null == missingReceipts ? _self._missingReceipts : missingReceipts // ignore: cast_nullable_to_non_nullable
as List<MissingReceiptIssue>,missingProviderInfo: null == missingProviderInfo ? _self._missingProviderInfo : missingProviderInfo // ignore: cast_nullable_to_non_nullable
as List<MissingProviderInfoIssue>,pendingRecurring: null == pendingRecurring ? _self._pendingRecurring : pendingRecurring // ignore: cast_nullable_to_non_nullable
as List<PendingRecurringIssue>,duplicateGroups: null == duplicateGroups ? _self._duplicateGroups : duplicateGroups // ignore: cast_nullable_to_non_nullable
as List<DuplicateExpenseGroup>,
  ));
}


}

/// @nodoc
mixin _$AnnualCheckinOverview {

 int get fiscalYear; List<MonthCheckinReport> get months; int get upToDateCount; int get eligibleMonthCount;
/// Create a copy of AnnualCheckinOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AnnualCheckinOverviewCopyWith<AnnualCheckinOverview> get copyWith => _$AnnualCheckinOverviewCopyWithImpl<AnnualCheckinOverview>(this as AnnualCheckinOverview, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AnnualCheckinOverview&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&const DeepCollectionEquality().equals(other.months, months)&&(identical(other.upToDateCount, upToDateCount) || other.upToDateCount == upToDateCount)&&(identical(other.eligibleMonthCount, eligibleMonthCount) || other.eligibleMonthCount == eligibleMonthCount));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,const DeepCollectionEquality().hash(months),upToDateCount,eligibleMonthCount);

@override
String toString() {
  return 'AnnualCheckinOverview(fiscalYear: $fiscalYear, months: $months, upToDateCount: $upToDateCount, eligibleMonthCount: $eligibleMonthCount)';
}


}

/// @nodoc
abstract mixin class $AnnualCheckinOverviewCopyWith<$Res>  {
  factory $AnnualCheckinOverviewCopyWith(AnnualCheckinOverview value, $Res Function(AnnualCheckinOverview) _then) = _$AnnualCheckinOverviewCopyWithImpl;
@useResult
$Res call({
 int fiscalYear, List<MonthCheckinReport> months, int upToDateCount, int eligibleMonthCount
});




}
/// @nodoc
class _$AnnualCheckinOverviewCopyWithImpl<$Res>
    implements $AnnualCheckinOverviewCopyWith<$Res> {
  _$AnnualCheckinOverviewCopyWithImpl(this._self, this._then);

  final AnnualCheckinOverview _self;
  final $Res Function(AnnualCheckinOverview) _then;

/// Create a copy of AnnualCheckinOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fiscalYear = null,Object? months = null,Object? upToDateCount = null,Object? eligibleMonthCount = null,}) {
  return _then(_self.copyWith(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,months: null == months ? _self.months : months // ignore: cast_nullable_to_non_nullable
as List<MonthCheckinReport>,upToDateCount: null == upToDateCount ? _self.upToDateCount : upToDateCount // ignore: cast_nullable_to_non_nullable
as int,eligibleMonthCount: null == eligibleMonthCount ? _self.eligibleMonthCount : eligibleMonthCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AnnualCheckinOverview].
extension AnnualCheckinOverviewPatterns on AnnualCheckinOverview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AnnualCheckinOverview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AnnualCheckinOverview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AnnualCheckinOverview value)  $default,){
final _that = this;
switch (_that) {
case _AnnualCheckinOverview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AnnualCheckinOverview value)?  $default,){
final _that = this;
switch (_that) {
case _AnnualCheckinOverview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int fiscalYear,  List<MonthCheckinReport> months,  int upToDateCount,  int eligibleMonthCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AnnualCheckinOverview() when $default != null:
return $default(_that.fiscalYear,_that.months,_that.upToDateCount,_that.eligibleMonthCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int fiscalYear,  List<MonthCheckinReport> months,  int upToDateCount,  int eligibleMonthCount)  $default,) {final _that = this;
switch (_that) {
case _AnnualCheckinOverview():
return $default(_that.fiscalYear,_that.months,_that.upToDateCount,_that.eligibleMonthCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int fiscalYear,  List<MonthCheckinReport> months,  int upToDateCount,  int eligibleMonthCount)?  $default,) {final _that = this;
switch (_that) {
case _AnnualCheckinOverview() when $default != null:
return $default(_that.fiscalYear,_that.months,_that.upToDateCount,_that.eligibleMonthCount);case _:
  return null;

}
}

}

/// @nodoc


class _AnnualCheckinOverview implements AnnualCheckinOverview {
  const _AnnualCheckinOverview({required this.fiscalYear, required final  List<MonthCheckinReport> months, required this.upToDateCount, required this.eligibleMonthCount}): _months = months;
  

@override final  int fiscalYear;
 final  List<MonthCheckinReport> _months;
@override List<MonthCheckinReport> get months {
  if (_months is EqualUnmodifiableListView) return _months;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_months);
}

@override final  int upToDateCount;
@override final  int eligibleMonthCount;

/// Create a copy of AnnualCheckinOverview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AnnualCheckinOverviewCopyWith<_AnnualCheckinOverview> get copyWith => __$AnnualCheckinOverviewCopyWithImpl<_AnnualCheckinOverview>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AnnualCheckinOverview&&(identical(other.fiscalYear, fiscalYear) || other.fiscalYear == fiscalYear)&&const DeepCollectionEquality().equals(other._months, _months)&&(identical(other.upToDateCount, upToDateCount) || other.upToDateCount == upToDateCount)&&(identical(other.eligibleMonthCount, eligibleMonthCount) || other.eligibleMonthCount == eligibleMonthCount));
}


@override
int get hashCode => Object.hash(runtimeType,fiscalYear,const DeepCollectionEquality().hash(_months),upToDateCount,eligibleMonthCount);

@override
String toString() {
  return 'AnnualCheckinOverview(fiscalYear: $fiscalYear, months: $months, upToDateCount: $upToDateCount, eligibleMonthCount: $eligibleMonthCount)';
}


}

/// @nodoc
abstract mixin class _$AnnualCheckinOverviewCopyWith<$Res> implements $AnnualCheckinOverviewCopyWith<$Res> {
  factory _$AnnualCheckinOverviewCopyWith(_AnnualCheckinOverview value, $Res Function(_AnnualCheckinOverview) _then) = __$AnnualCheckinOverviewCopyWithImpl;
@override @useResult
$Res call({
 int fiscalYear, List<MonthCheckinReport> months, int upToDateCount, int eligibleMonthCount
});




}
/// @nodoc
class __$AnnualCheckinOverviewCopyWithImpl<$Res>
    implements _$AnnualCheckinOverviewCopyWith<$Res> {
  __$AnnualCheckinOverviewCopyWithImpl(this._self, this._then);

  final _AnnualCheckinOverview _self;
  final $Res Function(_AnnualCheckinOverview) _then;

/// Create a copy of AnnualCheckinOverview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fiscalYear = null,Object? months = null,Object? upToDateCount = null,Object? eligibleMonthCount = null,}) {
  return _then(_AnnualCheckinOverview(
fiscalYear: null == fiscalYear ? _self.fiscalYear : fiscalYear // ignore: cast_nullable_to_non_nullable
as int,months: null == months ? _self._months : months // ignore: cast_nullable_to_non_nullable
as List<MonthCheckinReport>,upToDateCount: null == upToDateCount ? _self.upToDateCount : upToDateCount // ignore: cast_nullable_to_non_nullable
as int,eligibleMonthCount: null == eligibleMonthCount ? _self.eligibleMonthCount : eligibleMonthCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
