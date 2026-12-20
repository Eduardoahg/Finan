// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_lock_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppLockState {

 LockRecord? get record;/// Something is stored but cannot be read: only a new PIN, after
/// confirming the account, opens the app.
 bool get unreadable; bool get locked;/// A PIN is being checked.
 bool get checking;
/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppLockStateCopyWith<AppLockState> get copyWith => _$AppLockStateCopyWithImpl<AppLockState>(this as AppLockState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppLockState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppLockState&&(identical(other.record, _this.record) || other.record == _this.record)&&(identical(other.unreadable, _this.unreadable) || other.unreadable == _this.unreadable)&&(identical(other.locked, _this.locked) || other.locked == _this.locked)&&(identical(other.checking, _this.checking) || other.checking == _this.checking));
}


@override
int get hashCode {
  final _this = this as AppLockState;
  return Object.hash(runtimeType,_this.record,_this.unreadable,_this.locked,_this.checking);
}

@override
String toString() {
  final _this = this as AppLockState;
  return 'AppLockState(record: ${_this.record}, unreadable: ${_this.unreadable}, locked: ${_this.locked}, checking: ${_this.checking})';
}


}

/// @nodoc
abstract mixin class $AppLockStateCopyWith<$Res>  {
  factory $AppLockStateCopyWith(AppLockState value, $Res Function(AppLockState) _then) = _$AppLockStateCopyWithImpl;
@useResult
$Res call({
 LockRecord? record, bool unreadable, bool locked, bool checking
});


$LockRecordCopyWith<$Res>? get record;

}
/// @nodoc
class _$AppLockStateCopyWithImpl<$Res>
    implements $AppLockStateCopyWith<$Res> {
  _$AppLockStateCopyWithImpl(this._self, this._then);

  final AppLockState _self;
  final $Res Function(AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? record = freezed,Object? unreadable = null,Object? locked = null,Object? checking = null,}) {
  return _then(AppLockState(
record: freezed == record ? _self.record : record // ignore: cast_nullable_to_non_nullable
as LockRecord?,unreadable: null == unreadable ? _self.unreadable : unreadable // ignore: cast_nullable_to_non_nullable
as bool,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,checking: null == checking ? _self.checking : checking // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LockRecordCopyWith<$Res>? get record {
    if (_self.record == null) {
    return null;
  }

  return $LockRecordCopyWith<$Res>(_self.record!, (value) {
    return _then(_self.copyWith(record: value));
  });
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LockRecord? record,  bool unreadable,  bool locked,  bool checking)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.record,_that.unreadable,_that.locked,_that.checking);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LockRecord? record,  bool unreadable,  bool locked,  bool checking)  $default,) {final _that = this;
switch (_that) {
case _AppLockState():
return $default(_that.record,_that.unreadable,_that.locked,_that.checking);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LockRecord? record,  bool unreadable,  bool locked,  bool checking)?  $default,) {final _that = this;
switch (_that) {
case _AppLockState() when $default != null:
return $default(_that.record,_that.unreadable,_that.locked,_that.checking);case _:
  return null;

}
}

}

/// @nodoc


class _AppLockState extends AppLockState {
  const _AppLockState({this.record, this.unreadable = false, this.locked = false, this.checking = false}): super._();
  

@override final  LockRecord? record;
/// Something is stored but cannot be read: only a new PIN, after
/// confirming the account, opens the app.
@override@JsonKey() final  bool unreadable;
@override@JsonKey() final  bool locked;
/// A PIN is being checked.
@override@JsonKey() final  bool checking;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppLockStateCopyWith<_AppLockState> get copyWith => __$AppLockStateCopyWithImpl<_AppLockState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppLockState&&(identical(other.record, record) || other.record == record)&&(identical(other.unreadable, unreadable) || other.unreadable == unreadable)&&(identical(other.locked, locked) || other.locked == locked)&&(identical(other.checking, checking) || other.checking == checking));
}


@override
int get hashCode {
    return Object.hash(runtimeType,record,unreadable,locked,checking);
}

@override
String toString() {
    return 'AppLockState(record: $record, unreadable: $unreadable, locked: $locked, checking: $checking)';
}


}

/// @nodoc
abstract mixin class _$AppLockStateCopyWith<$Res> implements $AppLockStateCopyWith<$Res> {
  factory _$AppLockStateCopyWith(_AppLockState value, $Res Function(_AppLockState) _then) = __$AppLockStateCopyWithImpl;
@override @useResult
$Res call({
 LockRecord? record, bool unreadable, bool locked, bool checking
});


@override $LockRecordCopyWith<$Res>? get record;

}
/// @nodoc
class __$AppLockStateCopyWithImpl<$Res>
    implements _$AppLockStateCopyWith<$Res> {
  __$AppLockStateCopyWithImpl(this._self, this._then);

  final _AppLockState _self;
  final $Res Function(_AppLockState) _then;

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? record = freezed,Object? unreadable = null,Object? locked = null,Object? checking = null,}) {
  return _then(_AppLockState(
record: freezed == record ? _self.record : record // ignore: cast_nullable_to_non_nullable
as LockRecord?,unreadable: null == unreadable ? _self.unreadable : unreadable // ignore: cast_nullable_to_non_nullable
as bool,locked: null == locked ? _self.locked : locked // ignore: cast_nullable_to_non_nullable
as bool,checking: null == checking ? _self.checking : checking // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AppLockState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LockRecordCopyWith<$Res>? get record {
    if (_self.record == null) {
    return null;
  }

  return $LockRecordCopyWith<$Res>(_self.record!, (value) {
    return _then(_self.copyWith(record: value));
  });
}
}

// dart format on
