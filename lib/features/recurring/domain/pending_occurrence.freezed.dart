// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pending_occurrence.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PendingOccurrence {

 String get ruleId; String get dueOn; String get enteredOn; PendingReason get reason; int get noticesSent;
/// Create a copy of PendingOccurrence
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingOccurrenceCopyWith<PendingOccurrence> get copyWith => _$PendingOccurrenceCopyWithImpl<PendingOccurrence>(this as PendingOccurrence, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PendingOccurrence;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingOccurrence&&(identical(other.ruleId, _this.ruleId) || other.ruleId == _this.ruleId)&&(identical(other.dueOn, _this.dueOn) || other.dueOn == _this.dueOn)&&(identical(other.enteredOn, _this.enteredOn) || other.enteredOn == _this.enteredOn)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.noticesSent, _this.noticesSent) || other.noticesSent == _this.noticesSent));
}


@override
int get hashCode {
  final _this = this as PendingOccurrence;
  return Object.hash(runtimeType,_this.ruleId,_this.dueOn,_this.enteredOn,_this.reason,_this.noticesSent);
}

@override
String toString() {
  final _this = this as PendingOccurrence;
  return 'PendingOccurrence(ruleId: ${_this.ruleId}, dueOn: ${_this.dueOn}, enteredOn: ${_this.enteredOn}, reason: ${_this.reason}, noticesSent: ${_this.noticesSent})';
}


}

/// @nodoc
abstract mixin class $PendingOccurrenceCopyWith<$Res>  {
  factory $PendingOccurrenceCopyWith(PendingOccurrence value, $Res Function(PendingOccurrence) _then) = _$PendingOccurrenceCopyWithImpl;
@useResult
$Res call({
 String ruleId, String dueOn, String enteredOn, PendingReason reason, int noticesSent
});




}
/// @nodoc
class _$PendingOccurrenceCopyWithImpl<$Res>
    implements $PendingOccurrenceCopyWith<$Res> {
  _$PendingOccurrenceCopyWithImpl(this._self, this._then);

  final PendingOccurrence _self;
  final $Res Function(PendingOccurrence) _then;

/// Create a copy of PendingOccurrence
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ruleId = null,Object? dueOn = null,Object? enteredOn = null,Object? reason = null,Object? noticesSent = null,}) {
  return _then(PendingOccurrence(
ruleId: null == ruleId ? _self.ruleId : ruleId // ignore: cast_nullable_to_non_nullable
as String,dueOn: null == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as String,enteredOn: null == enteredOn ? _self.enteredOn : enteredOn // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as PendingReason,noticesSent: null == noticesSent ? _self.noticesSent : noticesSent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PendingOccurrence].
extension PendingOccurrencePatterns on PendingOccurrence {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingOccurrence value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingOccurrence() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingOccurrence value)  $default,){
final _that = this;
switch (_that) {
case _PendingOccurrence():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingOccurrence value)?  $default,){
final _that = this;
switch (_that) {
case _PendingOccurrence() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String ruleId,  String dueOn,  String enteredOn,  PendingReason reason,  int noticesSent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingOccurrence() when $default != null:
return $default(_that.ruleId,_that.dueOn,_that.enteredOn,_that.reason,_that.noticesSent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String ruleId,  String dueOn,  String enteredOn,  PendingReason reason,  int noticesSent)  $default,) {final _that = this;
switch (_that) {
case _PendingOccurrence():
return $default(_that.ruleId,_that.dueOn,_that.enteredOn,_that.reason,_that.noticesSent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String ruleId,  String dueOn,  String enteredOn,  PendingReason reason,  int noticesSent)?  $default,) {final _that = this;
switch (_that) {
case _PendingOccurrence() when $default != null:
return $default(_that.ruleId,_that.dueOn,_that.enteredOn,_that.reason,_that.noticesSent);case _:
  return null;

}
}

}

/// @nodoc


class _PendingOccurrence implements PendingOccurrence {
  const _PendingOccurrence({required this.ruleId, required this.dueOn, required this.enteredOn, required this.reason, required this.noticesSent});
  

@override final  String ruleId;
@override final  String dueOn;
@override final  String enteredOn;
@override final  PendingReason reason;
@override final  int noticesSent;

/// Create a copy of PendingOccurrence
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingOccurrenceCopyWith<_PendingOccurrence> get copyWith => __$PendingOccurrenceCopyWithImpl<_PendingOccurrence>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingOccurrence&&(identical(other.ruleId, ruleId) || other.ruleId == ruleId)&&(identical(other.dueOn, dueOn) || other.dueOn == dueOn)&&(identical(other.enteredOn, enteredOn) || other.enteredOn == enteredOn)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.noticesSent, noticesSent) || other.noticesSent == noticesSent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,ruleId,dueOn,enteredOn,reason,noticesSent);
}

@override
String toString() {
    return 'PendingOccurrence(ruleId: $ruleId, dueOn: $dueOn, enteredOn: $enteredOn, reason: $reason, noticesSent: $noticesSent)';
}


}

/// @nodoc
abstract mixin class _$PendingOccurrenceCopyWith<$Res> implements $PendingOccurrenceCopyWith<$Res> {
  factory _$PendingOccurrenceCopyWith(_PendingOccurrence value, $Res Function(_PendingOccurrence) _then) = __$PendingOccurrenceCopyWithImpl;
@override @useResult
$Res call({
 String ruleId, String dueOn, String enteredOn, PendingReason reason, int noticesSent
});




}
/// @nodoc
class __$PendingOccurrenceCopyWithImpl<$Res>
    implements _$PendingOccurrenceCopyWith<$Res> {
  __$PendingOccurrenceCopyWithImpl(this._self, this._then);

  final _PendingOccurrence _self;
  final $Res Function(_PendingOccurrence) _then;

/// Create a copy of PendingOccurrence
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ruleId = null,Object? dueOn = null,Object? enteredOn = null,Object? reason = null,Object? noticesSent = null,}) {
  return _then(_PendingOccurrence(
ruleId: null == ruleId ? _self.ruleId : ruleId // ignore: cast_nullable_to_non_nullable
as String,dueOn: null == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as String,enteredOn: null == enteredOn ? _self.enteredOn : enteredOn // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as PendingReason,noticesSent: null == noticesSent ? _self.noticesSent : noticesSent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
