// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_lock_controller.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppLockState {

 bool get enabled; BiometricGracePeriod get gracePeriod; bool get isLocked; bool get isPrivacyOverlayVisible; bool get isAuthenticating; DateTime? get lastBackgroundedAt; AppLockError? get authError;
/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLockStateCopyWith<AppLockState> get copyWith => _$AppLockStateCopyWithImpl<AppLockState>(this as AppLockState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLockState&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.gracePeriod, gracePeriod) || other.gracePeriod == gracePeriod)&&(identical(other.isLocked, isLocked) || other.isLocked == isLocked)&&(identical(other.isPrivacyOverlayVisible, isPrivacyOverlayVisible) || other.isPrivacyOverlayVisible == isPrivacyOverlayVisible)&&(identical(other.isAuthenticating, isAuthenticating) || other.isAuthenticating == isAuthenticating)&&(identical(other.lastBackgroundedAt, lastBackgroundedAt) || other.lastBackgroundedAt == lastBackgroundedAt)&&(identical(other.authError, authError) || other.authError == authError));
}


@override
int get hashCode => Object.hash(runtimeType,enabled,gracePeriod,isLocked,isPrivacyOverlayVisible,isAuthenticating,lastBackgroundedAt,authError);

@override
String toString() {
  return 'AppLockState(enabled: $enabled, gracePeriod: $gracePeriod, isLocked: $isLocked, isPrivacyOverlayVisible: $isPrivacyOverlayVisible, isAuthenticating: $isAuthenticating, lastBackgroundedAt: $lastBackgroundedAt, authError: $authError)';
}


}

/// @nodoc
abstract mixin class $AppLockStateCopyWith<$Res>  {
  factory $AppLockStateCopyWith(AppLockState value, $Res Function(AppLockState) _then) = _$AppLockStateCopyWithImpl;
@useResult
$Res call({
 bool enabled, BiometricGracePeriod gracePeriod, bool isLocked, bool isPrivacyOverlayVisible, bool isAuthenticating, DateTime? lastBackgroundedAt, AppLockError? authError
});




}
/// @nodoc
class _$AppLockStateCopyWithImpl<$Res>
    implements $AppLockStateCopyWith<$Res> {
  _$AppLockStateCopyWithImpl(this._self, this._then);

  final AppLockState _self;
  final $Res Function(AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? gracePeriod = null,Object? isLocked = null,Object? isPrivacyOverlayVisible = null,Object? isAuthenticating = null,Object? lastBackgroundedAt = freezed,Object? authError = freezed,}) {
  return _then(_self.copyWith(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,gracePeriod: null == gracePeriod ? _self.gracePeriod : gracePeriod // ignore: cast_nullable_to_non_nullable
as BiometricGracePeriod,isLocked: null == isLocked ? _self.isLocked : isLocked // ignore: cast_nullable_to_non_nullable
as bool,isPrivacyOverlayVisible: null == isPrivacyOverlayVisible ? _self.isPrivacyOverlayVisible : isPrivacyOverlayVisible // ignore: cast_nullable_to_non_nullable
as bool,isAuthenticating: null == isAuthenticating ? _self.isAuthenticating : isAuthenticating // ignore: cast_nullable_to_non_nullable
as bool,lastBackgroundedAt: freezed == lastBackgroundedAt ? _self.lastBackgroundedAt : lastBackgroundedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,authError: freezed == authError ? _self.authError : authError // ignore: cast_nullable_to_non_nullable
as AppLockError?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppLockState].
extension AppLockStatePatterns on AppLockState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppLockState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppLockState value)  $default,){
final _that = this;
switch (_that) {
case _AppLockState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppLockState value)?  $default,){
final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enabled,  BiometricGracePeriod gracePeriod,  bool isLocked,  bool isPrivacyOverlayVisible,  bool isAuthenticating,  DateTime? lastBackgroundedAt,  AppLockError? authError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.enabled,_that.gracePeriod,_that.isLocked,_that.isPrivacyOverlayVisible,_that.isAuthenticating,_that.lastBackgroundedAt,_that.authError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enabled,  BiometricGracePeriod gracePeriod,  bool isLocked,  bool isPrivacyOverlayVisible,  bool isAuthenticating,  DateTime? lastBackgroundedAt,  AppLockError? authError)  $default,) {final _that = this;
switch (_that) {
case _AppLockState():
return $default(_that.enabled,_that.gracePeriod,_that.isLocked,_that.isPrivacyOverlayVisible,_that.isAuthenticating,_that.lastBackgroundedAt,_that.authError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enabled,  BiometricGracePeriod gracePeriod,  bool isLocked,  bool isPrivacyOverlayVisible,  bool isAuthenticating,  DateTime? lastBackgroundedAt,  AppLockError? authError)?  $default,) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.enabled,_that.gracePeriod,_that.isLocked,_that.isPrivacyOverlayVisible,_that.isAuthenticating,_that.lastBackgroundedAt,_that.authError);case _:
  return null;

}
}

}

/// @nodoc


class _AppLockState implements AppLockState {
  const _AppLockState({required this.enabled, required this.gracePeriod, required this.isLocked, required this.isPrivacyOverlayVisible, this.isAuthenticating = false, this.lastBackgroundedAt, this.authError});
  

@override final  bool enabled;
@override final  BiometricGracePeriod gracePeriod;
@override final  bool isLocked;
@override final  bool isPrivacyOverlayVisible;
@override@JsonKey() final  bool isAuthenticating;
@override final  DateTime? lastBackgroundedAt;
@override final  AppLockError? authError;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLockStateCopyWith<_AppLockState> get copyWith => __$AppLockStateCopyWithImpl<_AppLockState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLockState&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.gracePeriod, gracePeriod) || other.gracePeriod == gracePeriod)&&(identical(other.isLocked, isLocked) || other.isLocked == isLocked)&&(identical(other.isPrivacyOverlayVisible, isPrivacyOverlayVisible) || other.isPrivacyOverlayVisible == isPrivacyOverlayVisible)&&(identical(other.isAuthenticating, isAuthenticating) || other.isAuthenticating == isAuthenticating)&&(identical(other.lastBackgroundedAt, lastBackgroundedAt) || other.lastBackgroundedAt == lastBackgroundedAt)&&(identical(other.authError, authError) || other.authError == authError));
}


@override
int get hashCode => Object.hash(runtimeType,enabled,gracePeriod,isLocked,isPrivacyOverlayVisible,isAuthenticating,lastBackgroundedAt,authError);

@override
String toString() {
  return 'AppLockState(enabled: $enabled, gracePeriod: $gracePeriod, isLocked: $isLocked, isPrivacyOverlayVisible: $isPrivacyOverlayVisible, isAuthenticating: $isAuthenticating, lastBackgroundedAt: $lastBackgroundedAt, authError: $authError)';
}


}

/// @nodoc
abstract mixin class _$AppLockStateCopyWith<$Res> implements $AppLockStateCopyWith<$Res> {
  factory _$AppLockStateCopyWith(_AppLockState value, $Res Function(_AppLockState) _then) = __$AppLockStateCopyWithImpl;
@override @useResult
$Res call({
 bool enabled, BiometricGracePeriod gracePeriod, bool isLocked, bool isPrivacyOverlayVisible, bool isAuthenticating, DateTime? lastBackgroundedAt, AppLockError? authError
});




}
/// @nodoc
class __$AppLockStateCopyWithImpl<$Res>
    implements _$AppLockStateCopyWith<$Res> {
  __$AppLockStateCopyWithImpl(this._self, this._then);

  final _AppLockState _self;
  final $Res Function(_AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = null,Object? gracePeriod = null,Object? isLocked = null,Object? isPrivacyOverlayVisible = null,Object? isAuthenticating = null,Object? lastBackgroundedAt = freezed,Object? authError = freezed,}) {
  return _then(_AppLockState(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,gracePeriod: null == gracePeriod ? _self.gracePeriod : gracePeriod // ignore: cast_nullable_to_non_nullable
as BiometricGracePeriod,isLocked: null == isLocked ? _self.isLocked : isLocked // ignore: cast_nullable_to_non_nullable
as bool,isPrivacyOverlayVisible: null == isPrivacyOverlayVisible ? _self.isPrivacyOverlayVisible : isPrivacyOverlayVisible // ignore: cast_nullable_to_non_nullable
as bool,isAuthenticating: null == isAuthenticating ? _self.isAuthenticating : isAuthenticating // ignore: cast_nullable_to_non_nullable
as bool,lastBackgroundedAt: freezed == lastBackgroundedAt ? _self.lastBackgroundedAt : lastBackgroundedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,authError: freezed == authError ? _self.authError : authError // ignore: cast_nullable_to_non_nullable
as AppLockError?,
  ));
}


}

// dart format on
