// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lock_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PinHash {

 String get salt; String get hash; int get memoryKib; int get iterations; int get lanes;
/// Create a copy of PinHash
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PinHashCopyWith<PinHash> get copyWith => _$PinHashCopyWithImpl<PinHash>(this as PinHash, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PinHash;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PinHash&&(identical(other.salt, _this.salt) || other.salt == _this.salt)&&(identical(other.hash, _this.hash) || other.hash == _this.hash)&&(identical(other.memoryKib, _this.memoryKib) || other.memoryKib == _this.memoryKib)&&(identical(other.iterations, _this.iterations) || other.iterations == _this.iterations)&&(identical(other.lanes, _this.lanes) || other.lanes == _this.lanes));
}


@override
int get hashCode {
  final _this = this as PinHash;
  return Object.hash(runtimeType,_this.salt,_this.hash,_this.memoryKib,_this.iterations,_this.lanes);
}

@override
String toString() {
  final _this = this as PinHash;
  return 'PinHash(salt: ${_this.salt}, hash: ${_this.hash}, memoryKib: ${_this.memoryKib}, iterations: ${_this.iterations}, lanes: ${_this.lanes})';
}


}

/// @nodoc
abstract mixin class $PinHashCopyWith<$Res>  {
  factory $PinHashCopyWith(PinHash value, $Res Function(PinHash) _then) = _$PinHashCopyWithImpl;
@useResult
$Res call({
 String salt, String hash, int memoryKib, int iterations, int lanes
});




}
/// @nodoc
class _$PinHashCopyWithImpl<$Res>
    implements $PinHashCopyWith<$Res> {
  _$PinHashCopyWithImpl(this._self, this._then);

  final PinHash _self;
  final $Res Function(PinHash) _then;

/// Create a copy of PinHash
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? salt = null,Object? hash = null,Object? memoryKib = null,Object? iterations = null,Object? lanes = null,}) {
  return _then(PinHash(
salt: null == salt ? _self.salt : salt // ignore: cast_nullable_to_non_nullable
as String,hash: null == hash ? _self.hash : hash // ignore: cast_nullable_to_non_nullable
as String,memoryKib: null == memoryKib ? _self.memoryKib : memoryKib // ignore: cast_nullable_to_non_nullable
as int,iterations: null == iterations ? _self.iterations : iterations // ignore: cast_nullable_to_non_nullable
as int,lanes: null == lanes ? _self.lanes : lanes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PinHash].
extension PinHashPatterns on PinHash {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PinHash value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PinHash() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PinHash value)  $default,){
final _that = this;
switch (_that) {
case _PinHash():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PinHash value)?  $default,){
final _that = this;
switch (_that) {
case _PinHash() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String salt,  String hash,  int memoryKib,  int iterations,  int lanes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PinHash() when $default != null:
return $default(_that.salt,_that.hash,_that.memoryKib,_that.iterations,_that.lanes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String salt,  String hash,  int memoryKib,  int iterations,  int lanes)  $default,) {final _that = this;
switch (_that) {
case _PinHash():
return $default(_that.salt,_that.hash,_that.memoryKib,_that.iterations,_that.lanes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String salt,  String hash,  int memoryKib,  int iterations,  int lanes)?  $default,) {final _that = this;
switch (_that) {
case _PinHash() when $default != null:
return $default(_that.salt,_that.hash,_that.memoryKib,_that.iterations,_that.lanes);case _:
  return null;

}
}

}

/// @nodoc


class _PinHash implements PinHash {
  const _PinHash({required this.salt, required this.hash, required this.memoryKib, required this.iterations, required this.lanes});
  

@override final  String salt;
@override final  String hash;
@override final  int memoryKib;
@override final  int iterations;
@override final  int lanes;

/// Create a copy of PinHash
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PinHashCopyWith<_PinHash> get copyWith => __$PinHashCopyWithImpl<_PinHash>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PinHash&&(identical(other.salt, salt) || other.salt == salt)&&(identical(other.hash, hash) || other.hash == hash)&&(identical(other.memoryKib, memoryKib) || other.memoryKib == memoryKib)&&(identical(other.iterations, iterations) || other.iterations == iterations)&&(identical(other.lanes, lanes) || other.lanes == lanes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,salt,hash,memoryKib,iterations,lanes);
}

@override
String toString() {
    return 'PinHash(salt: $salt, hash: $hash, memoryKib: $memoryKib, iterations: $iterations, lanes: $lanes)';
}


}

/// @nodoc
abstract mixin class _$PinHashCopyWith<$Res> implements $PinHashCopyWith<$Res> {
  factory _$PinHashCopyWith(_PinHash value, $Res Function(_PinHash) _then) = __$PinHashCopyWithImpl;
@override @useResult
$Res call({
 String salt, String hash, int memoryKib, int iterations, int lanes
});




}
/// @nodoc
class __$PinHashCopyWithImpl<$Res>
    implements _$PinHashCopyWith<$Res> {
  __$PinHashCopyWithImpl(this._self, this._then);

  final _PinHash _self;
  final $Res Function(_PinHash) _then;

/// Create a copy of PinHash
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? salt = null,Object? hash = null,Object? memoryKib = null,Object? iterations = null,Object? lanes = null,}) {
  return _then(_PinHash(
salt: null == salt ? _self.salt : salt // ignore: cast_nullable_to_non_nullable
as String,hash: null == hash ? _self.hash : hash // ignore: cast_nullable_to_non_nullable
as String,memoryKib: null == memoryKib ? _self.memoryKib : memoryKib // ignore: cast_nullable_to_non_nullable
as int,iterations: null == iterations ? _self.iterations : iterations // ignore: cast_nullable_to_non_nullable
as int,lanes: null == lanes ? _self.lanes : lanes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$LockRecord {

/// Null in a build without cloud.
 String? get userId; PinHash get pin;/// Wrong PINs in a row.
 int get failures;/// When the current wait began, in device ms.
 int? get blockedAtMs; bool get biometrics; AutoLockDelay get delay;/// Cover the app while its window is not in front (Windows and Web).
 bool get hideOnBlur;
/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LockRecordCopyWith<LockRecord> get copyWith => _$LockRecordCopyWithImpl<LockRecord>(this as LockRecord, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LockRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LockRecord&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.pin, _this.pin) || other.pin == _this.pin)&&(identical(other.failures, _this.failures) || other.failures == _this.failures)&&(identical(other.blockedAtMs, _this.blockedAtMs) || other.blockedAtMs == _this.blockedAtMs)&&(identical(other.biometrics, _this.biometrics) || other.biometrics == _this.biometrics)&&(identical(other.delay, _this.delay) || other.delay == _this.delay)&&(identical(other.hideOnBlur, _this.hideOnBlur) || other.hideOnBlur == _this.hideOnBlur));
}


@override
int get hashCode {
  final _this = this as LockRecord;
  return Object.hash(runtimeType,_this.userId,_this.pin,_this.failures,_this.blockedAtMs,_this.biometrics,_this.delay,_this.hideOnBlur);
}

@override
String toString() {
  final _this = this as LockRecord;
  return 'LockRecord(userId: ${_this.userId}, pin: ${_this.pin}, failures: ${_this.failures}, blockedAtMs: ${_this.blockedAtMs}, biometrics: ${_this.biometrics}, delay: ${_this.delay}, hideOnBlur: ${_this.hideOnBlur})';
}


}

/// @nodoc
abstract mixin class $LockRecordCopyWith<$Res>  {
  factory $LockRecordCopyWith(LockRecord value, $Res Function(LockRecord) _then) = _$LockRecordCopyWithImpl;
@useResult
$Res call({
 String? userId, PinHash pin, int failures, int? blockedAtMs, bool biometrics, AutoLockDelay delay, bool hideOnBlur
});


$PinHashCopyWith<$Res> get pin;

}
/// @nodoc
class _$LockRecordCopyWithImpl<$Res>
    implements $LockRecordCopyWith<$Res> {
  _$LockRecordCopyWithImpl(this._self, this._then);

  final LockRecord _self;
  final $Res Function(LockRecord) _then;

/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? userId = freezed,Object? pin = null,Object? failures = null,Object? blockedAtMs = freezed,Object? biometrics = null,Object? delay = null,Object? hideOnBlur = null,}) {
  return _then(LockRecord(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as PinHash,failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as int,blockedAtMs: freezed == blockedAtMs ? _self.blockedAtMs : blockedAtMs // ignore: cast_nullable_to_non_nullable
as int?,biometrics: null == biometrics ? _self.biometrics : biometrics // ignore: cast_nullable_to_non_nullable
as bool,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as AutoLockDelay,hideOnBlur: null == hideOnBlur ? _self.hideOnBlur : hideOnBlur // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PinHashCopyWith<$Res> get pin {
  
  return $PinHashCopyWith<$Res>(_self.pin, (value) {
    return _then(_self.copyWith(pin: value));
  });
}
}


/// Adds pattern-matching-related methods to [LockRecord].
extension LockRecordPatterns on LockRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LockRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LockRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LockRecord value)  $default,){
final _that = this;
switch (_that) {
case _LockRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LockRecord value)?  $default,){
final _that = this;
switch (_that) {
case _LockRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? userId,  PinHash pin,  int failures,  int? blockedAtMs,  bool biometrics,  AutoLockDelay delay,  bool hideOnBlur)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LockRecord() when $default != null:
return $default(_that.userId,_that.pin,_that.failures,_that.blockedAtMs,_that.biometrics,_that.delay,_that.hideOnBlur);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? userId,  PinHash pin,  int failures,  int? blockedAtMs,  bool biometrics,  AutoLockDelay delay,  bool hideOnBlur)  $default,) {final _that = this;
switch (_that) {
case _LockRecord():
return $default(_that.userId,_that.pin,_that.failures,_that.blockedAtMs,_that.biometrics,_that.delay,_that.hideOnBlur);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? userId,  PinHash pin,  int failures,  int? blockedAtMs,  bool biometrics,  AutoLockDelay delay,  bool hideOnBlur)?  $default,) {final _that = this;
switch (_that) {
case _LockRecord() when $default != null:
return $default(_that.userId,_that.pin,_that.failures,_that.blockedAtMs,_that.biometrics,_that.delay,_that.hideOnBlur);case _:
  return null;

}
}

}

/// @nodoc


class _LockRecord extends LockRecord {
  const _LockRecord({required this.userId, required this.pin, this.failures = 0, this.blockedAtMs, this.biometrics = false, this.delay = AutoLockDelay.oneMinute, this.hideOnBlur = true}): super._();
  

/// Null in a build without cloud.
@override final  String? userId;
@override final  PinHash pin;
/// Wrong PINs in a row.
@override@JsonKey() final  int failures;
/// When the current wait began, in device ms.
@override final  int? blockedAtMs;
@override@JsonKey() final  bool biometrics;
@override@JsonKey() final  AutoLockDelay delay;
/// Cover the app while its window is not in front (Windows and Web).
@override@JsonKey() final  bool hideOnBlur;

/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LockRecordCopyWith<_LockRecord> get copyWith => __$LockRecordCopyWithImpl<_LockRecord>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LockRecord&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.pin, pin) || other.pin == pin)&&(identical(other.failures, failures) || other.failures == failures)&&(identical(other.blockedAtMs, blockedAtMs) || other.blockedAtMs == blockedAtMs)&&(identical(other.biometrics, biometrics) || other.biometrics == biometrics)&&(identical(other.delay, delay) || other.delay == delay)&&(identical(other.hideOnBlur, hideOnBlur) || other.hideOnBlur == hideOnBlur));
}


@override
int get hashCode {
    return Object.hash(runtimeType,userId,pin,failures,blockedAtMs,biometrics,delay,hideOnBlur);
}

@override
String toString() {
    return 'LockRecord(userId: $userId, pin: $pin, failures: $failures, blockedAtMs: $blockedAtMs, biometrics: $biometrics, delay: $delay, hideOnBlur: $hideOnBlur)';
}


}

/// @nodoc
abstract mixin class _$LockRecordCopyWith<$Res> implements $LockRecordCopyWith<$Res> {
  factory _$LockRecordCopyWith(_LockRecord value, $Res Function(_LockRecord) _then) = __$LockRecordCopyWithImpl;
@override @useResult
$Res call({
 String? userId, PinHash pin, int failures, int? blockedAtMs, bool biometrics, AutoLockDelay delay, bool hideOnBlur
});


@override $PinHashCopyWith<$Res> get pin;

}
/// @nodoc
class __$LockRecordCopyWithImpl<$Res>
    implements _$LockRecordCopyWith<$Res> {
  __$LockRecordCopyWithImpl(this._self, this._then);

  final _LockRecord _self;
  final $Res Function(_LockRecord) _then;

/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? userId = freezed,Object? pin = null,Object? failures = null,Object? blockedAtMs = freezed,Object? biometrics = null,Object? delay = null,Object? hideOnBlur = null,}) {
  return _then(_LockRecord(
userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,pin: null == pin ? _self.pin : pin // ignore: cast_nullable_to_non_nullable
as PinHash,failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as int,blockedAtMs: freezed == blockedAtMs ? _self.blockedAtMs : blockedAtMs // ignore: cast_nullable_to_non_nullable
as int?,biometrics: null == biometrics ? _self.biometrics : biometrics // ignore: cast_nullable_to_non_nullable
as bool,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as AutoLockDelay,hideOnBlur: null == hideOnBlur ? _self.hideOnBlur : hideOnBlur // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of LockRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PinHashCopyWith<$Res> get pin {
  
  return $PinHashCopyWith<$Res>(_self.pin, (value) {
    return _then(_self.copyWith(pin: value));
  });
}
}

// dart format on
