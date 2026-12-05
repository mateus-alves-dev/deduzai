// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'backup_manifest.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BackupManifest {

 int get formatVersion; String get appVersion; int get schemaVersion; DateTime get createdAt; BackupCounts get counts; BackupFileEntry get database; List<BackupReceiptEntry> get receipts;
/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupManifestCopyWith<BackupManifest> get copyWith => _$BackupManifestCopyWithImpl<BackupManifest>(this as BackupManifest, _$identity);

  /// Serializes this BackupManifest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupManifest&&(identical(other.formatVersion, formatVersion) || other.formatVersion == formatVersion)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.counts, counts) || other.counts == counts)&&(identical(other.database, database) || other.database == database)&&const DeepCollectionEquality().equals(other.receipts, receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,formatVersion,appVersion,schemaVersion,createdAt,counts,database,const DeepCollectionEquality().hash(receipts));

@override
String toString() {
  return 'BackupManifest(formatVersion: $formatVersion, appVersion: $appVersion, schemaVersion: $schemaVersion, createdAt: $createdAt, counts: $counts, database: $database, receipts: $receipts)';
}


}

/// @nodoc
abstract mixin class $BackupManifestCopyWith<$Res>  {
  factory $BackupManifestCopyWith(BackupManifest value, $Res Function(BackupManifest) _then) = _$BackupManifestCopyWithImpl;
@useResult
$Res call({
 int formatVersion, String appVersion, int schemaVersion, DateTime createdAt, BackupCounts counts, BackupFileEntry database, List<BackupReceiptEntry> receipts
});


$BackupCountsCopyWith<$Res> get counts;$BackupFileEntryCopyWith<$Res> get database;

}
/// @nodoc
class _$BackupManifestCopyWithImpl<$Res>
    implements $BackupManifestCopyWith<$Res> {
  _$BackupManifestCopyWithImpl(this._self, this._then);

  final BackupManifest _self;
  final $Res Function(BackupManifest) _then;

/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? formatVersion = null,Object? appVersion = null,Object? schemaVersion = null,Object? createdAt = null,Object? counts = null,Object? database = null,Object? receipts = null,}) {
  return _then(_self.copyWith(
formatVersion: null == formatVersion ? _self.formatVersion : formatVersion // ignore: cast_nullable_to_non_nullable
as int,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as BackupCounts,database: null == database ? _self.database : database // ignore: cast_nullable_to_non_nullable
as BackupFileEntry,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<BackupReceiptEntry>,
  ));
}
/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupCountsCopyWith<$Res> get counts {
  
  return $BackupCountsCopyWith<$Res>(_self.counts, (value) {
    return _then(_self.copyWith(counts: value));
  });
}/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFileEntryCopyWith<$Res> get database {
  
  return $BackupFileEntryCopyWith<$Res>(_self.database, (value) {
    return _then(_self.copyWith(database: value));
  });
}
}


/// Adds pattern-matching-related methods to [BackupManifest].
extension BackupManifestPatterns on BackupManifest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupManifest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupManifest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupManifest value)  $default,){
final _that = this;
switch (_that) {
case _BackupManifest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupManifest value)?  $default,){
final _that = this;
switch (_that) {
case _BackupManifest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int formatVersion,  String appVersion,  int schemaVersion,  DateTime createdAt,  BackupCounts counts,  BackupFileEntry database,  List<BackupReceiptEntry> receipts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupManifest() when $default != null:
return $default(_that.formatVersion,_that.appVersion,_that.schemaVersion,_that.createdAt,_that.counts,_that.database,_that.receipts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int formatVersion,  String appVersion,  int schemaVersion,  DateTime createdAt,  BackupCounts counts,  BackupFileEntry database,  List<BackupReceiptEntry> receipts)  $default,) {final _that = this;
switch (_that) {
case _BackupManifest():
return $default(_that.formatVersion,_that.appVersion,_that.schemaVersion,_that.createdAt,_that.counts,_that.database,_that.receipts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int formatVersion,  String appVersion,  int schemaVersion,  DateTime createdAt,  BackupCounts counts,  BackupFileEntry database,  List<BackupReceiptEntry> receipts)?  $default,) {final _that = this;
switch (_that) {
case _BackupManifest() when $default != null:
return $default(_that.formatVersion,_that.appVersion,_that.schemaVersion,_that.createdAt,_that.counts,_that.database,_that.receipts);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(explicitToJson: true)
class _BackupManifest implements BackupManifest {
  const _BackupManifest({required this.formatVersion, required this.appVersion, required this.schemaVersion, required this.createdAt, required this.counts, required this.database, required final  List<BackupReceiptEntry> receipts}): _receipts = receipts;
  factory _BackupManifest.fromJson(Map<String, dynamic> json) => _$BackupManifestFromJson(json);

@override final  int formatVersion;
@override final  String appVersion;
@override final  int schemaVersion;
@override final  DateTime createdAt;
@override final  BackupCounts counts;
@override final  BackupFileEntry database;
 final  List<BackupReceiptEntry> _receipts;
@override List<BackupReceiptEntry> get receipts {
  if (_receipts is EqualUnmodifiableListView) return _receipts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_receipts);
}


/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupManifestCopyWith<_BackupManifest> get copyWith => __$BackupManifestCopyWithImpl<_BackupManifest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BackupManifestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupManifest&&(identical(other.formatVersion, formatVersion) || other.formatVersion == formatVersion)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.counts, counts) || other.counts == counts)&&(identical(other.database, database) || other.database == database)&&const DeepCollectionEquality().equals(other._receipts, _receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,formatVersion,appVersion,schemaVersion,createdAt,counts,database,const DeepCollectionEquality().hash(_receipts));

@override
String toString() {
  return 'BackupManifest(formatVersion: $formatVersion, appVersion: $appVersion, schemaVersion: $schemaVersion, createdAt: $createdAt, counts: $counts, database: $database, receipts: $receipts)';
}


}

/// @nodoc
abstract mixin class _$BackupManifestCopyWith<$Res> implements $BackupManifestCopyWith<$Res> {
  factory _$BackupManifestCopyWith(_BackupManifest value, $Res Function(_BackupManifest) _then) = __$BackupManifestCopyWithImpl;
@override @useResult
$Res call({
 int formatVersion, String appVersion, int schemaVersion, DateTime createdAt, BackupCounts counts, BackupFileEntry database, List<BackupReceiptEntry> receipts
});


@override $BackupCountsCopyWith<$Res> get counts;@override $BackupFileEntryCopyWith<$Res> get database;

}
/// @nodoc
class __$BackupManifestCopyWithImpl<$Res>
    implements _$BackupManifestCopyWith<$Res> {
  __$BackupManifestCopyWithImpl(this._self, this._then);

  final _BackupManifest _self;
  final $Res Function(_BackupManifest) _then;

/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? formatVersion = null,Object? appVersion = null,Object? schemaVersion = null,Object? createdAt = null,Object? counts = null,Object? database = null,Object? receipts = null,}) {
  return _then(_BackupManifest(
formatVersion: null == formatVersion ? _self.formatVersion : formatVersion // ignore: cast_nullable_to_non_nullable
as int,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as BackupCounts,database: null == database ? _self.database : database // ignore: cast_nullable_to_non_nullable
as BackupFileEntry,receipts: null == receipts ? _self._receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<BackupReceiptEntry>,
  ));
}

/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupCountsCopyWith<$Res> get counts {
  
  return $BackupCountsCopyWith<$Res>(_self.counts, (value) {
    return _then(_self.copyWith(counts: value));
  });
}/// Create a copy of BackupManifest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupFileEntryCopyWith<$Res> get database {
  
  return $BackupFileEntryCopyWith<$Res>(_self.database, (value) {
    return _then(_self.copyWith(database: value));
  });
}
}


/// @nodoc
mixin _$BackupCounts {

 int get expenses; int get archivedExpenses; int get receipts; int get dependents; int get recurringExpenses;
/// Create a copy of BackupCounts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupCountsCopyWith<BackupCounts> get copyWith => _$BackupCountsCopyWithImpl<BackupCounts>(this as BackupCounts, _$identity);

  /// Serializes this BackupCounts to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupCounts&&(identical(other.expenses, expenses) || other.expenses == expenses)&&(identical(other.archivedExpenses, archivedExpenses) || other.archivedExpenses == archivedExpenses)&&(identical(other.receipts, receipts) || other.receipts == receipts)&&(identical(other.dependents, dependents) || other.dependents == dependents)&&(identical(other.recurringExpenses, recurringExpenses) || other.recurringExpenses == recurringExpenses));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expenses,archivedExpenses,receipts,dependents,recurringExpenses);

@override
String toString() {
  return 'BackupCounts(expenses: $expenses, archivedExpenses: $archivedExpenses, receipts: $receipts, dependents: $dependents, recurringExpenses: $recurringExpenses)';
}


}

/// @nodoc
abstract mixin class $BackupCountsCopyWith<$Res>  {
  factory $BackupCountsCopyWith(BackupCounts value, $Res Function(BackupCounts) _then) = _$BackupCountsCopyWithImpl;
@useResult
$Res call({
 int expenses, int archivedExpenses, int receipts, int dependents, int recurringExpenses
});




}
/// @nodoc
class _$BackupCountsCopyWithImpl<$Res>
    implements $BackupCountsCopyWith<$Res> {
  _$BackupCountsCopyWithImpl(this._self, this._then);

  final BackupCounts _self;
  final $Res Function(BackupCounts) _then;

/// Create a copy of BackupCounts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expenses = null,Object? archivedExpenses = null,Object? receipts = null,Object? dependents = null,Object? recurringExpenses = null,}) {
  return _then(_self.copyWith(
expenses: null == expenses ? _self.expenses : expenses // ignore: cast_nullable_to_non_nullable
as int,archivedExpenses: null == archivedExpenses ? _self.archivedExpenses : archivedExpenses // ignore: cast_nullable_to_non_nullable
as int,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as int,dependents: null == dependents ? _self.dependents : dependents // ignore: cast_nullable_to_non_nullable
as int,recurringExpenses: null == recurringExpenses ? _self.recurringExpenses : recurringExpenses // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BackupCounts].
extension BackupCountsPatterns on BackupCounts {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupCounts value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupCounts() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupCounts value)  $default,){
final _that = this;
switch (_that) {
case _BackupCounts():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupCounts value)?  $default,){
final _that = this;
switch (_that) {
case _BackupCounts() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int expenses,  int archivedExpenses,  int receipts,  int dependents,  int recurringExpenses)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupCounts() when $default != null:
return $default(_that.expenses,_that.archivedExpenses,_that.receipts,_that.dependents,_that.recurringExpenses);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int expenses,  int archivedExpenses,  int receipts,  int dependents,  int recurringExpenses)  $default,) {final _that = this;
switch (_that) {
case _BackupCounts():
return $default(_that.expenses,_that.archivedExpenses,_that.receipts,_that.dependents,_that.recurringExpenses);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int expenses,  int archivedExpenses,  int receipts,  int dependents,  int recurringExpenses)?  $default,) {final _that = this;
switch (_that) {
case _BackupCounts() when $default != null:
return $default(_that.expenses,_that.archivedExpenses,_that.receipts,_that.dependents,_that.recurringExpenses);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BackupCounts implements BackupCounts {
  const _BackupCounts({required this.expenses, required this.archivedExpenses, required this.receipts, required this.dependents, required this.recurringExpenses});
  factory _BackupCounts.fromJson(Map<String, dynamic> json) => _$BackupCountsFromJson(json);

@override final  int expenses;
@override final  int archivedExpenses;
@override final  int receipts;
@override final  int dependents;
@override final  int recurringExpenses;

/// Create a copy of BackupCounts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupCountsCopyWith<_BackupCounts> get copyWith => __$BackupCountsCopyWithImpl<_BackupCounts>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BackupCountsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupCounts&&(identical(other.expenses, expenses) || other.expenses == expenses)&&(identical(other.archivedExpenses, archivedExpenses) || other.archivedExpenses == archivedExpenses)&&(identical(other.receipts, receipts) || other.receipts == receipts)&&(identical(other.dependents, dependents) || other.dependents == dependents)&&(identical(other.recurringExpenses, recurringExpenses) || other.recurringExpenses == recurringExpenses));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expenses,archivedExpenses,receipts,dependents,recurringExpenses);

@override
String toString() {
  return 'BackupCounts(expenses: $expenses, archivedExpenses: $archivedExpenses, receipts: $receipts, dependents: $dependents, recurringExpenses: $recurringExpenses)';
}


}

/// @nodoc
abstract mixin class _$BackupCountsCopyWith<$Res> implements $BackupCountsCopyWith<$Res> {
  factory _$BackupCountsCopyWith(_BackupCounts value, $Res Function(_BackupCounts) _then) = __$BackupCountsCopyWithImpl;
@override @useResult
$Res call({
 int expenses, int archivedExpenses, int receipts, int dependents, int recurringExpenses
});




}
/// @nodoc
class __$BackupCountsCopyWithImpl<$Res>
    implements _$BackupCountsCopyWith<$Res> {
  __$BackupCountsCopyWithImpl(this._self, this._then);

  final _BackupCounts _self;
  final $Res Function(_BackupCounts) _then;

/// Create a copy of BackupCounts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expenses = null,Object? archivedExpenses = null,Object? receipts = null,Object? dependents = null,Object? recurringExpenses = null,}) {
  return _then(_BackupCounts(
expenses: null == expenses ? _self.expenses : expenses // ignore: cast_nullable_to_non_nullable
as int,archivedExpenses: null == archivedExpenses ? _self.archivedExpenses : archivedExpenses // ignore: cast_nullable_to_non_nullable
as int,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as int,dependents: null == dependents ? _self.dependents : dependents // ignore: cast_nullable_to_non_nullable
as int,recurringExpenses: null == recurringExpenses ? _self.recurringExpenses : recurringExpenses // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$BackupFileEntry {

 String get entry; int get sizeBytes; String get sha256;
/// Create a copy of BackupFileEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupFileEntryCopyWith<BackupFileEntry> get copyWith => _$BackupFileEntryCopyWithImpl<BackupFileEntry>(this as BackupFileEntry, _$identity);

  /// Serializes this BackupFileEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupFileEntry&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,entry,sizeBytes,sha256);

@override
String toString() {
  return 'BackupFileEntry(entry: $entry, sizeBytes: $sizeBytes, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class $BackupFileEntryCopyWith<$Res>  {
  factory $BackupFileEntryCopyWith(BackupFileEntry value, $Res Function(BackupFileEntry) _then) = _$BackupFileEntryCopyWithImpl;
@useResult
$Res call({
 String entry, int sizeBytes, String sha256
});




}
/// @nodoc
class _$BackupFileEntryCopyWithImpl<$Res>
    implements $BackupFileEntryCopyWith<$Res> {
  _$BackupFileEntryCopyWithImpl(this._self, this._then);

  final BackupFileEntry _self;
  final $Res Function(BackupFileEntry) _then;

/// Create a copy of BackupFileEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entry = null,Object? sizeBytes = null,Object? sha256 = null,}) {
  return _then(_self.copyWith(
entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BackupFileEntry].
extension BackupFileEntryPatterns on BackupFileEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupFileEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupFileEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupFileEntry value)  $default,){
final _that = this;
switch (_that) {
case _BackupFileEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupFileEntry value)?  $default,){
final _that = this;
switch (_that) {
case _BackupFileEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String entry,  int sizeBytes,  String sha256)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupFileEntry() when $default != null:
return $default(_that.entry,_that.sizeBytes,_that.sha256);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String entry,  int sizeBytes,  String sha256)  $default,) {final _that = this;
switch (_that) {
case _BackupFileEntry():
return $default(_that.entry,_that.sizeBytes,_that.sha256);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String entry,  int sizeBytes,  String sha256)?  $default,) {final _that = this;
switch (_that) {
case _BackupFileEntry() when $default != null:
return $default(_that.entry,_that.sizeBytes,_that.sha256);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BackupFileEntry implements BackupFileEntry {
  const _BackupFileEntry({required this.entry, required this.sizeBytes, required this.sha256});
  factory _BackupFileEntry.fromJson(Map<String, dynamic> json) => _$BackupFileEntryFromJson(json);

@override final  String entry;
@override final  int sizeBytes;
@override final  String sha256;

/// Create a copy of BackupFileEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupFileEntryCopyWith<_BackupFileEntry> get copyWith => __$BackupFileEntryCopyWithImpl<_BackupFileEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BackupFileEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupFileEntry&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,entry,sizeBytes,sha256);

@override
String toString() {
  return 'BackupFileEntry(entry: $entry, sizeBytes: $sizeBytes, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class _$BackupFileEntryCopyWith<$Res> implements $BackupFileEntryCopyWith<$Res> {
  factory _$BackupFileEntryCopyWith(_BackupFileEntry value, $Res Function(_BackupFileEntry) _then) = __$BackupFileEntryCopyWithImpl;
@override @useResult
$Res call({
 String entry, int sizeBytes, String sha256
});




}
/// @nodoc
class __$BackupFileEntryCopyWithImpl<$Res>
    implements _$BackupFileEntryCopyWith<$Res> {
  __$BackupFileEntryCopyWithImpl(this._self, this._then);

  final _BackupFileEntry _self;
  final $Res Function(_BackupFileEntry) _then;

/// Create a copy of BackupFileEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entry = null,Object? sizeBytes = null,Object? sha256 = null,}) {
  return _then(_BackupFileEntry(
entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$BackupReceiptEntry {

 String get receiptId; String get entry; String get fileName; int get sizeBytes; String get sha256;
/// Create a copy of BackupReceiptEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupReceiptEntryCopyWith<BackupReceiptEntry> get copyWith => _$BackupReceiptEntryCopyWithImpl<BackupReceiptEntry>(this as BackupReceiptEntry, _$identity);

  /// Serializes this BackupReceiptEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupReceiptEntry&&(identical(other.receiptId, receiptId) || other.receiptId == receiptId)&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,receiptId,entry,fileName,sizeBytes,sha256);

@override
String toString() {
  return 'BackupReceiptEntry(receiptId: $receiptId, entry: $entry, fileName: $fileName, sizeBytes: $sizeBytes, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class $BackupReceiptEntryCopyWith<$Res>  {
  factory $BackupReceiptEntryCopyWith(BackupReceiptEntry value, $Res Function(BackupReceiptEntry) _then) = _$BackupReceiptEntryCopyWithImpl;
@useResult
$Res call({
 String receiptId, String entry, String fileName, int sizeBytes, String sha256
});




}
/// @nodoc
class _$BackupReceiptEntryCopyWithImpl<$Res>
    implements $BackupReceiptEntryCopyWith<$Res> {
  _$BackupReceiptEntryCopyWithImpl(this._self, this._then);

  final BackupReceiptEntry _self;
  final $Res Function(BackupReceiptEntry) _then;

/// Create a copy of BackupReceiptEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? receiptId = null,Object? entry = null,Object? fileName = null,Object? sizeBytes = null,Object? sha256 = null,}) {
  return _then(_self.copyWith(
receiptId: null == receiptId ? _self.receiptId : receiptId // ignore: cast_nullable_to_non_nullable
as String,entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BackupReceiptEntry].
extension BackupReceiptEntryPatterns on BackupReceiptEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupReceiptEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupReceiptEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupReceiptEntry value)  $default,){
final _that = this;
switch (_that) {
case _BackupReceiptEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupReceiptEntry value)?  $default,){
final _that = this;
switch (_that) {
case _BackupReceiptEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String receiptId,  String entry,  String fileName,  int sizeBytes,  String sha256)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupReceiptEntry() when $default != null:
return $default(_that.receiptId,_that.entry,_that.fileName,_that.sizeBytes,_that.sha256);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String receiptId,  String entry,  String fileName,  int sizeBytes,  String sha256)  $default,) {final _that = this;
switch (_that) {
case _BackupReceiptEntry():
return $default(_that.receiptId,_that.entry,_that.fileName,_that.sizeBytes,_that.sha256);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String receiptId,  String entry,  String fileName,  int sizeBytes,  String sha256)?  $default,) {final _that = this;
switch (_that) {
case _BackupReceiptEntry() when $default != null:
return $default(_that.receiptId,_that.entry,_that.fileName,_that.sizeBytes,_that.sha256);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BackupReceiptEntry implements BackupReceiptEntry {
  const _BackupReceiptEntry({required this.receiptId, required this.entry, required this.fileName, required this.sizeBytes, required this.sha256});
  factory _BackupReceiptEntry.fromJson(Map<String, dynamic> json) => _$BackupReceiptEntryFromJson(json);

@override final  String receiptId;
@override final  String entry;
@override final  String fileName;
@override final  int sizeBytes;
@override final  String sha256;

/// Create a copy of BackupReceiptEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupReceiptEntryCopyWith<_BackupReceiptEntry> get copyWith => __$BackupReceiptEntryCopyWithImpl<_BackupReceiptEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BackupReceiptEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupReceiptEntry&&(identical(other.receiptId, receiptId) || other.receiptId == receiptId)&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,receiptId,entry,fileName,sizeBytes,sha256);

@override
String toString() {
  return 'BackupReceiptEntry(receiptId: $receiptId, entry: $entry, fileName: $fileName, sizeBytes: $sizeBytes, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class _$BackupReceiptEntryCopyWith<$Res> implements $BackupReceiptEntryCopyWith<$Res> {
  factory _$BackupReceiptEntryCopyWith(_BackupReceiptEntry value, $Res Function(_BackupReceiptEntry) _then) = __$BackupReceiptEntryCopyWithImpl;
@override @useResult
$Res call({
 String receiptId, String entry, String fileName, int sizeBytes, String sha256
});




}
/// @nodoc
class __$BackupReceiptEntryCopyWithImpl<$Res>
    implements _$BackupReceiptEntryCopyWith<$Res> {
  __$BackupReceiptEntryCopyWithImpl(this._self, this._then);

  final _BackupReceiptEntry _self;
  final $Res Function(_BackupReceiptEntry) _then;

/// Create a copy of BackupReceiptEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? receiptId = null,Object? entry = null,Object? fileName = null,Object? sizeBytes = null,Object? sha256 = null,}) {
  return _then(_BackupReceiptEntry(
receiptId: null == receiptId ? _self.receiptId : receiptId // ignore: cast_nullable_to_non_nullable
as String,entry: null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$BackupResult {

 String get archivePath; String get fileName; BackupManifest get manifest; int get sizeBytes; int get missingReceiptsCount;
/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BackupResultCopyWith<BackupResult> get copyWith => _$BackupResultCopyWithImpl<BackupResult>(this as BackupResult, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BackupResult&&(identical(other.archivePath, archivePath) || other.archivePath == archivePath)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.manifest, manifest) || other.manifest == manifest)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.missingReceiptsCount, missingReceiptsCount) || other.missingReceiptsCount == missingReceiptsCount));
}


@override
int get hashCode => Object.hash(runtimeType,archivePath,fileName,manifest,sizeBytes,missingReceiptsCount);

@override
String toString() {
  return 'BackupResult(archivePath: $archivePath, fileName: $fileName, manifest: $manifest, sizeBytes: $sizeBytes, missingReceiptsCount: $missingReceiptsCount)';
}


}

/// @nodoc
abstract mixin class $BackupResultCopyWith<$Res>  {
  factory $BackupResultCopyWith(BackupResult value, $Res Function(BackupResult) _then) = _$BackupResultCopyWithImpl;
@useResult
$Res call({
 String archivePath, String fileName, BackupManifest manifest, int sizeBytes, int missingReceiptsCount
});


$BackupManifestCopyWith<$Res> get manifest;

}
/// @nodoc
class _$BackupResultCopyWithImpl<$Res>
    implements $BackupResultCopyWith<$Res> {
  _$BackupResultCopyWithImpl(this._self, this._then);

  final BackupResult _self;
  final $Res Function(BackupResult) _then;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? archivePath = null,Object? fileName = null,Object? manifest = null,Object? sizeBytes = null,Object? missingReceiptsCount = null,}) {
  return _then(_self.copyWith(
archivePath: null == archivePath ? _self.archivePath : archivePath // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,manifest: null == manifest ? _self.manifest : manifest // ignore: cast_nullable_to_non_nullable
as BackupManifest,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,missingReceiptsCount: null == missingReceiptsCount ? _self.missingReceiptsCount : missingReceiptsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupManifestCopyWith<$Res> get manifest {
  
  return $BackupManifestCopyWith<$Res>(_self.manifest, (value) {
    return _then(_self.copyWith(manifest: value));
  });
}
}


/// Adds pattern-matching-related methods to [BackupResult].
extension BackupResultPatterns on BackupResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BackupResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BackupResult value)  $default,){
final _that = this;
switch (_that) {
case _BackupResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BackupResult value)?  $default,){
final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String archivePath,  String fileName,  BackupManifest manifest,  int sizeBytes,  int missingReceiptsCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
return $default(_that.archivePath,_that.fileName,_that.manifest,_that.sizeBytes,_that.missingReceiptsCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String archivePath,  String fileName,  BackupManifest manifest,  int sizeBytes,  int missingReceiptsCount)  $default,) {final _that = this;
switch (_that) {
case _BackupResult():
return $default(_that.archivePath,_that.fileName,_that.manifest,_that.sizeBytes,_that.missingReceiptsCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String archivePath,  String fileName,  BackupManifest manifest,  int sizeBytes,  int missingReceiptsCount)?  $default,) {final _that = this;
switch (_that) {
case _BackupResult() when $default != null:
return $default(_that.archivePath,_that.fileName,_that.manifest,_that.sizeBytes,_that.missingReceiptsCount);case _:
  return null;

}
}

}

/// @nodoc


class _BackupResult implements BackupResult {
  const _BackupResult({required this.archivePath, required this.fileName, required this.manifest, required this.sizeBytes, this.missingReceiptsCount = 0});
  

@override final  String archivePath;
@override final  String fileName;
@override final  BackupManifest manifest;
@override final  int sizeBytes;
@override@JsonKey() final  int missingReceiptsCount;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BackupResultCopyWith<_BackupResult> get copyWith => __$BackupResultCopyWithImpl<_BackupResult>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BackupResult&&(identical(other.archivePath, archivePath) || other.archivePath == archivePath)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.manifest, manifest) || other.manifest == manifest)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.missingReceiptsCount, missingReceiptsCount) || other.missingReceiptsCount == missingReceiptsCount));
}


@override
int get hashCode => Object.hash(runtimeType,archivePath,fileName,manifest,sizeBytes,missingReceiptsCount);

@override
String toString() {
  return 'BackupResult(archivePath: $archivePath, fileName: $fileName, manifest: $manifest, sizeBytes: $sizeBytes, missingReceiptsCount: $missingReceiptsCount)';
}


}

/// @nodoc
abstract mixin class _$BackupResultCopyWith<$Res> implements $BackupResultCopyWith<$Res> {
  factory _$BackupResultCopyWith(_BackupResult value, $Res Function(_BackupResult) _then) = __$BackupResultCopyWithImpl;
@override @useResult
$Res call({
 String archivePath, String fileName, BackupManifest manifest, int sizeBytes, int missingReceiptsCount
});


@override $BackupManifestCopyWith<$Res> get manifest;

}
/// @nodoc
class __$BackupResultCopyWithImpl<$Res>
    implements _$BackupResultCopyWith<$Res> {
  __$BackupResultCopyWithImpl(this._self, this._then);

  final _BackupResult _self;
  final $Res Function(_BackupResult) _then;

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? archivePath = null,Object? fileName = null,Object? manifest = null,Object? sizeBytes = null,Object? missingReceiptsCount = null,}) {
  return _then(_BackupResult(
archivePath: null == archivePath ? _self.archivePath : archivePath // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,manifest: null == manifest ? _self.manifest : manifest // ignore: cast_nullable_to_non_nullable
as BackupManifest,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,missingReceiptsCount: null == missingReceiptsCount ? _self.missingReceiptsCount : missingReceiptsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of BackupResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupManifestCopyWith<$Res> get manifest {
  
  return $BackupManifestCopyWith<$Res>(_self.manifest, (value) {
    return _then(_self.copyWith(manifest: value));
  });
}
}

/// @nodoc
mixin _$RestorePreview {

 DateTime get createdAt; String get appVersion; int get schemaVersion; int get expenseCount; int get archivedExpenseCount; int get receiptCount; int get dependentCount; int get recurringExpenseCount; int get databaseSizeBytes;
/// Create a copy of RestorePreview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestorePreviewCopyWith<RestorePreview> get copyWith => _$RestorePreviewCopyWithImpl<RestorePreview>(this as RestorePreview, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestorePreview&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.expenseCount, expenseCount) || other.expenseCount == expenseCount)&&(identical(other.archivedExpenseCount, archivedExpenseCount) || other.archivedExpenseCount == archivedExpenseCount)&&(identical(other.receiptCount, receiptCount) || other.receiptCount == receiptCount)&&(identical(other.dependentCount, dependentCount) || other.dependentCount == dependentCount)&&(identical(other.recurringExpenseCount, recurringExpenseCount) || other.recurringExpenseCount == recurringExpenseCount)&&(identical(other.databaseSizeBytes, databaseSizeBytes) || other.databaseSizeBytes == databaseSizeBytes));
}


@override
int get hashCode => Object.hash(runtimeType,createdAt,appVersion,schemaVersion,expenseCount,archivedExpenseCount,receiptCount,dependentCount,recurringExpenseCount,databaseSizeBytes);

@override
String toString() {
  return 'RestorePreview(createdAt: $createdAt, appVersion: $appVersion, schemaVersion: $schemaVersion, expenseCount: $expenseCount, archivedExpenseCount: $archivedExpenseCount, receiptCount: $receiptCount, dependentCount: $dependentCount, recurringExpenseCount: $recurringExpenseCount, databaseSizeBytes: $databaseSizeBytes)';
}


}

/// @nodoc
abstract mixin class $RestorePreviewCopyWith<$Res>  {
  factory $RestorePreviewCopyWith(RestorePreview value, $Res Function(RestorePreview) _then) = _$RestorePreviewCopyWithImpl;
@useResult
$Res call({
 DateTime createdAt, String appVersion, int schemaVersion, int expenseCount, int archivedExpenseCount, int receiptCount, int dependentCount, int recurringExpenseCount, int databaseSizeBytes
});




}
/// @nodoc
class _$RestorePreviewCopyWithImpl<$Res>
    implements $RestorePreviewCopyWith<$Res> {
  _$RestorePreviewCopyWithImpl(this._self, this._then);

  final RestorePreview _self;
  final $Res Function(RestorePreview) _then;

/// Create a copy of RestorePreview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? createdAt = null,Object? appVersion = null,Object? schemaVersion = null,Object? expenseCount = null,Object? archivedExpenseCount = null,Object? receiptCount = null,Object? dependentCount = null,Object? recurringExpenseCount = null,Object? databaseSizeBytes = null,}) {
  return _then(_self.copyWith(
createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,expenseCount: null == expenseCount ? _self.expenseCount : expenseCount // ignore: cast_nullable_to_non_nullable
as int,archivedExpenseCount: null == archivedExpenseCount ? _self.archivedExpenseCount : archivedExpenseCount // ignore: cast_nullable_to_non_nullable
as int,receiptCount: null == receiptCount ? _self.receiptCount : receiptCount // ignore: cast_nullable_to_non_nullable
as int,dependentCount: null == dependentCount ? _self.dependentCount : dependentCount // ignore: cast_nullable_to_non_nullable
as int,recurringExpenseCount: null == recurringExpenseCount ? _self.recurringExpenseCount : recurringExpenseCount // ignore: cast_nullable_to_non_nullable
as int,databaseSizeBytes: null == databaseSizeBytes ? _self.databaseSizeBytes : databaseSizeBytes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RestorePreview].
extension RestorePreviewPatterns on RestorePreview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RestorePreview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RestorePreview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RestorePreview value)  $default,){
final _that = this;
switch (_that) {
case _RestorePreview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RestorePreview value)?  $default,){
final _that = this;
switch (_that) {
case _RestorePreview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime createdAt,  String appVersion,  int schemaVersion,  int expenseCount,  int archivedExpenseCount,  int receiptCount,  int dependentCount,  int recurringExpenseCount,  int databaseSizeBytes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RestorePreview() when $default != null:
return $default(_that.createdAt,_that.appVersion,_that.schemaVersion,_that.expenseCount,_that.archivedExpenseCount,_that.receiptCount,_that.dependentCount,_that.recurringExpenseCount,_that.databaseSizeBytes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime createdAt,  String appVersion,  int schemaVersion,  int expenseCount,  int archivedExpenseCount,  int receiptCount,  int dependentCount,  int recurringExpenseCount,  int databaseSizeBytes)  $default,) {final _that = this;
switch (_that) {
case _RestorePreview():
return $default(_that.createdAt,_that.appVersion,_that.schemaVersion,_that.expenseCount,_that.archivedExpenseCount,_that.receiptCount,_that.dependentCount,_that.recurringExpenseCount,_that.databaseSizeBytes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime createdAt,  String appVersion,  int schemaVersion,  int expenseCount,  int archivedExpenseCount,  int receiptCount,  int dependentCount,  int recurringExpenseCount,  int databaseSizeBytes)?  $default,) {final _that = this;
switch (_that) {
case _RestorePreview() when $default != null:
return $default(_that.createdAt,_that.appVersion,_that.schemaVersion,_that.expenseCount,_that.archivedExpenseCount,_that.receiptCount,_that.dependentCount,_that.recurringExpenseCount,_that.databaseSizeBytes);case _:
  return null;

}
}

}

/// @nodoc


class _RestorePreview implements RestorePreview {
  const _RestorePreview({required this.createdAt, required this.appVersion, required this.schemaVersion, required this.expenseCount, required this.archivedExpenseCount, required this.receiptCount, required this.dependentCount, required this.recurringExpenseCount, required this.databaseSizeBytes});
  

@override final  DateTime createdAt;
@override final  String appVersion;
@override final  int schemaVersion;
@override final  int expenseCount;
@override final  int archivedExpenseCount;
@override final  int receiptCount;
@override final  int dependentCount;
@override final  int recurringExpenseCount;
@override final  int databaseSizeBytes;

/// Create a copy of RestorePreview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestorePreviewCopyWith<_RestorePreview> get copyWith => __$RestorePreviewCopyWithImpl<_RestorePreview>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestorePreview&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.schemaVersion, schemaVersion) || other.schemaVersion == schemaVersion)&&(identical(other.expenseCount, expenseCount) || other.expenseCount == expenseCount)&&(identical(other.archivedExpenseCount, archivedExpenseCount) || other.archivedExpenseCount == archivedExpenseCount)&&(identical(other.receiptCount, receiptCount) || other.receiptCount == receiptCount)&&(identical(other.dependentCount, dependentCount) || other.dependentCount == dependentCount)&&(identical(other.recurringExpenseCount, recurringExpenseCount) || other.recurringExpenseCount == recurringExpenseCount)&&(identical(other.databaseSizeBytes, databaseSizeBytes) || other.databaseSizeBytes == databaseSizeBytes));
}


@override
int get hashCode => Object.hash(runtimeType,createdAt,appVersion,schemaVersion,expenseCount,archivedExpenseCount,receiptCount,dependentCount,recurringExpenseCount,databaseSizeBytes);

@override
String toString() {
  return 'RestorePreview(createdAt: $createdAt, appVersion: $appVersion, schemaVersion: $schemaVersion, expenseCount: $expenseCount, archivedExpenseCount: $archivedExpenseCount, receiptCount: $receiptCount, dependentCount: $dependentCount, recurringExpenseCount: $recurringExpenseCount, databaseSizeBytes: $databaseSizeBytes)';
}


}

/// @nodoc
abstract mixin class _$RestorePreviewCopyWith<$Res> implements $RestorePreviewCopyWith<$Res> {
  factory _$RestorePreviewCopyWith(_RestorePreview value, $Res Function(_RestorePreview) _then) = __$RestorePreviewCopyWithImpl;
@override @useResult
$Res call({
 DateTime createdAt, String appVersion, int schemaVersion, int expenseCount, int archivedExpenseCount, int receiptCount, int dependentCount, int recurringExpenseCount, int databaseSizeBytes
});




}
/// @nodoc
class __$RestorePreviewCopyWithImpl<$Res>
    implements _$RestorePreviewCopyWith<$Res> {
  __$RestorePreviewCopyWithImpl(this._self, this._then);

  final _RestorePreview _self;
  final $Res Function(_RestorePreview) _then;

/// Create a copy of RestorePreview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? createdAt = null,Object? appVersion = null,Object? schemaVersion = null,Object? expenseCount = null,Object? archivedExpenseCount = null,Object? receiptCount = null,Object? dependentCount = null,Object? recurringExpenseCount = null,Object? databaseSizeBytes = null,}) {
  return _then(_RestorePreview(
createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,schemaVersion: null == schemaVersion ? _self.schemaVersion : schemaVersion // ignore: cast_nullable_to_non_nullable
as int,expenseCount: null == expenseCount ? _self.expenseCount : expenseCount // ignore: cast_nullable_to_non_nullable
as int,archivedExpenseCount: null == archivedExpenseCount ? _self.archivedExpenseCount : archivedExpenseCount // ignore: cast_nullable_to_non_nullable
as int,receiptCount: null == receiptCount ? _self.receiptCount : receiptCount // ignore: cast_nullable_to_non_nullable
as int,dependentCount: null == dependentCount ? _self.dependentCount : dependentCount // ignore: cast_nullable_to_non_nullable
as int,recurringExpenseCount: null == recurringExpenseCount ? _self.recurringExpenseCount : recurringExpenseCount // ignore: cast_nullable_to_non_nullable
as int,databaseSizeBytes: null == databaseSizeBytes ? _self.databaseSizeBytes : databaseSizeBytes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$StagedBackup {

 String get stagingDirPath; String get databaseFilePath; String get receiptsDirPath; BackupManifest get manifest; RestorePreview get preview;
/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StagedBackupCopyWith<StagedBackup> get copyWith => _$StagedBackupCopyWithImpl<StagedBackup>(this as StagedBackup, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StagedBackup&&(identical(other.stagingDirPath, stagingDirPath) || other.stagingDirPath == stagingDirPath)&&(identical(other.databaseFilePath, databaseFilePath) || other.databaseFilePath == databaseFilePath)&&(identical(other.receiptsDirPath, receiptsDirPath) || other.receiptsDirPath == receiptsDirPath)&&(identical(other.manifest, manifest) || other.manifest == manifest)&&(identical(other.preview, preview) || other.preview == preview));
}


@override
int get hashCode => Object.hash(runtimeType,stagingDirPath,databaseFilePath,receiptsDirPath,manifest,preview);

@override
String toString() {
  return 'StagedBackup(stagingDirPath: $stagingDirPath, databaseFilePath: $databaseFilePath, receiptsDirPath: $receiptsDirPath, manifest: $manifest, preview: $preview)';
}


}

/// @nodoc
abstract mixin class $StagedBackupCopyWith<$Res>  {
  factory $StagedBackupCopyWith(StagedBackup value, $Res Function(StagedBackup) _then) = _$StagedBackupCopyWithImpl;
@useResult
$Res call({
 String stagingDirPath, String databaseFilePath, String receiptsDirPath, BackupManifest manifest, RestorePreview preview
});


$BackupManifestCopyWith<$Res> get manifest;$RestorePreviewCopyWith<$Res> get preview;

}
/// @nodoc
class _$StagedBackupCopyWithImpl<$Res>
    implements $StagedBackupCopyWith<$Res> {
  _$StagedBackupCopyWithImpl(this._self, this._then);

  final StagedBackup _self;
  final $Res Function(StagedBackup) _then;

/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? stagingDirPath = null,Object? databaseFilePath = null,Object? receiptsDirPath = null,Object? manifest = null,Object? preview = null,}) {
  return _then(_self.copyWith(
stagingDirPath: null == stagingDirPath ? _self.stagingDirPath : stagingDirPath // ignore: cast_nullable_to_non_nullable
as String,databaseFilePath: null == databaseFilePath ? _self.databaseFilePath : databaseFilePath // ignore: cast_nullable_to_non_nullable
as String,receiptsDirPath: null == receiptsDirPath ? _self.receiptsDirPath : receiptsDirPath // ignore: cast_nullable_to_non_nullable
as String,manifest: null == manifest ? _self.manifest : manifest // ignore: cast_nullable_to_non_nullable
as BackupManifest,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as RestorePreview,
  ));
}
/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupManifestCopyWith<$Res> get manifest {
  
  return $BackupManifestCopyWith<$Res>(_self.manifest, (value) {
    return _then(_self.copyWith(manifest: value));
  });
}/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestorePreviewCopyWith<$Res> get preview {
  
  return $RestorePreviewCopyWith<$Res>(_self.preview, (value) {
    return _then(_self.copyWith(preview: value));
  });
}
}


/// Adds pattern-matching-related methods to [StagedBackup].
extension StagedBackupPatterns on StagedBackup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StagedBackup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StagedBackup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StagedBackup value)  $default,){
final _that = this;
switch (_that) {
case _StagedBackup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StagedBackup value)?  $default,){
final _that = this;
switch (_that) {
case _StagedBackup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String stagingDirPath,  String databaseFilePath,  String receiptsDirPath,  BackupManifest manifest,  RestorePreview preview)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StagedBackup() when $default != null:
return $default(_that.stagingDirPath,_that.databaseFilePath,_that.receiptsDirPath,_that.manifest,_that.preview);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String stagingDirPath,  String databaseFilePath,  String receiptsDirPath,  BackupManifest manifest,  RestorePreview preview)  $default,) {final _that = this;
switch (_that) {
case _StagedBackup():
return $default(_that.stagingDirPath,_that.databaseFilePath,_that.receiptsDirPath,_that.manifest,_that.preview);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String stagingDirPath,  String databaseFilePath,  String receiptsDirPath,  BackupManifest manifest,  RestorePreview preview)?  $default,) {final _that = this;
switch (_that) {
case _StagedBackup() when $default != null:
return $default(_that.stagingDirPath,_that.databaseFilePath,_that.receiptsDirPath,_that.manifest,_that.preview);case _:
  return null;

}
}

}

/// @nodoc


class _StagedBackup implements StagedBackup {
  const _StagedBackup({required this.stagingDirPath, required this.databaseFilePath, required this.receiptsDirPath, required this.manifest, required this.preview});
  

@override final  String stagingDirPath;
@override final  String databaseFilePath;
@override final  String receiptsDirPath;
@override final  BackupManifest manifest;
@override final  RestorePreview preview;

/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StagedBackupCopyWith<_StagedBackup> get copyWith => __$StagedBackupCopyWithImpl<_StagedBackup>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StagedBackup&&(identical(other.stagingDirPath, stagingDirPath) || other.stagingDirPath == stagingDirPath)&&(identical(other.databaseFilePath, databaseFilePath) || other.databaseFilePath == databaseFilePath)&&(identical(other.receiptsDirPath, receiptsDirPath) || other.receiptsDirPath == receiptsDirPath)&&(identical(other.manifest, manifest) || other.manifest == manifest)&&(identical(other.preview, preview) || other.preview == preview));
}


@override
int get hashCode => Object.hash(runtimeType,stagingDirPath,databaseFilePath,receiptsDirPath,manifest,preview);

@override
String toString() {
  return 'StagedBackup(stagingDirPath: $stagingDirPath, databaseFilePath: $databaseFilePath, receiptsDirPath: $receiptsDirPath, manifest: $manifest, preview: $preview)';
}


}

/// @nodoc
abstract mixin class _$StagedBackupCopyWith<$Res> implements $StagedBackupCopyWith<$Res> {
  factory _$StagedBackupCopyWith(_StagedBackup value, $Res Function(_StagedBackup) _then) = __$StagedBackupCopyWithImpl;
@override @useResult
$Res call({
 String stagingDirPath, String databaseFilePath, String receiptsDirPath, BackupManifest manifest, RestorePreview preview
});


@override $BackupManifestCopyWith<$Res> get manifest;@override $RestorePreviewCopyWith<$Res> get preview;

}
/// @nodoc
class __$StagedBackupCopyWithImpl<$Res>
    implements _$StagedBackupCopyWith<$Res> {
  __$StagedBackupCopyWithImpl(this._self, this._then);

  final _StagedBackup _self;
  final $Res Function(_StagedBackup) _then;

/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? stagingDirPath = null,Object? databaseFilePath = null,Object? receiptsDirPath = null,Object? manifest = null,Object? preview = null,}) {
  return _then(_StagedBackup(
stagingDirPath: null == stagingDirPath ? _self.stagingDirPath : stagingDirPath // ignore: cast_nullable_to_non_nullable
as String,databaseFilePath: null == databaseFilePath ? _self.databaseFilePath : databaseFilePath // ignore: cast_nullable_to_non_nullable
as String,receiptsDirPath: null == receiptsDirPath ? _self.receiptsDirPath : receiptsDirPath // ignore: cast_nullable_to_non_nullable
as String,manifest: null == manifest ? _self.manifest : manifest // ignore: cast_nullable_to_non_nullable
as BackupManifest,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as RestorePreview,
  ));
}

/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BackupManifestCopyWith<$Res> get manifest {
  
  return $BackupManifestCopyWith<$Res>(_self.manifest, (value) {
    return _then(_self.copyWith(manifest: value));
  });
}/// Create a copy of StagedBackup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestorePreviewCopyWith<$Res> get preview {
  
  return $RestorePreviewCopyWith<$Res>(_self.preview, (value) {
    return _then(_self.copyWith(preview: value));
  });
}
}

// dart format on
