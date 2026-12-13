// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_statement_note.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CardStatementNote {

 String get accountId;/// Local date `YYYY-MM-DD` of the statement cut.
 String get statementOn; int get minPaymentMinor;
/// Create a copy of CardStatementNote
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardStatementNoteCopyWith<CardStatementNote> get copyWith => _$CardStatementNoteCopyWithImpl<CardStatementNote>(this as CardStatementNote, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CardStatementNote;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardStatementNote&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.statementOn, _this.statementOn) || other.statementOn == _this.statementOn)&&(identical(other.minPaymentMinor, _this.minPaymentMinor) || other.minPaymentMinor == _this.minPaymentMinor));
}


@override
int get hashCode {
  final _this = this as CardStatementNote;
  return Object.hash(runtimeType,_this.accountId,_this.statementOn,_this.minPaymentMinor);
}

@override
String toString() {
  final _this = this as CardStatementNote;
  return 'CardStatementNote(accountId: ${_this.accountId}, statementOn: ${_this.statementOn}, minPaymentMinor: ${_this.minPaymentMinor})';
}


}

/// @nodoc
abstract mixin class $CardStatementNoteCopyWith<$Res>  {
  factory $CardStatementNoteCopyWith(CardStatementNote value, $Res Function(CardStatementNote) _then) = _$CardStatementNoteCopyWithImpl;
@useResult
$Res call({
 String accountId, String statementOn, int minPaymentMinor
});




}
/// @nodoc
class _$CardStatementNoteCopyWithImpl<$Res>
    implements $CardStatementNoteCopyWith<$Res> {
  _$CardStatementNoteCopyWithImpl(this._self, this._then);

  final CardStatementNote _self;
  final $Res Function(CardStatementNote) _then;

/// Create a copy of CardStatementNote
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = null,Object? statementOn = null,Object? minPaymentMinor = null,}) {
  return _then(CardStatementNote(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,statementOn: null == statementOn ? _self.statementOn : statementOn // ignore: cast_nullable_to_non_nullable
as String,minPaymentMinor: null == minPaymentMinor ? _self.minPaymentMinor : minPaymentMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CardStatementNote].
extension CardStatementNotePatterns on CardStatementNote {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardStatementNote value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardStatementNote() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardStatementNote value)  $default,){
final _that = this;
switch (_that) {
case _CardStatementNote():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardStatementNote value)?  $default,){
final _that = this;
switch (_that) {
case _CardStatementNote() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accountId,  String statementOn,  int minPaymentMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardStatementNote() when $default != null:
return $default(_that.accountId,_that.statementOn,_that.minPaymentMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accountId,  String statementOn,  int minPaymentMinor)  $default,) {final _that = this;
switch (_that) {
case _CardStatementNote():
return $default(_that.accountId,_that.statementOn,_that.minPaymentMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accountId,  String statementOn,  int minPaymentMinor)?  $default,) {final _that = this;
switch (_that) {
case _CardStatementNote() when $default != null:
return $default(_that.accountId,_that.statementOn,_that.minPaymentMinor);case _:
  return null;

}
}

}

/// @nodoc


class _CardStatementNote implements CardStatementNote {
  const _CardStatementNote({required this.accountId, required this.statementOn, required this.minPaymentMinor});
  

@override final  String accountId;
/// Local date `YYYY-MM-DD` of the statement cut.
@override final  String statementOn;
@override final  int minPaymentMinor;

/// Create a copy of CardStatementNote
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardStatementNoteCopyWith<_CardStatementNote> get copyWith => __$CardStatementNoteCopyWithImpl<_CardStatementNote>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardStatementNote&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.statementOn, statementOn) || other.statementOn == statementOn)&&(identical(other.minPaymentMinor, minPaymentMinor) || other.minPaymentMinor == minPaymentMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accountId,statementOn,minPaymentMinor);
}

@override
String toString() {
    return 'CardStatementNote(accountId: $accountId, statementOn: $statementOn, minPaymentMinor: $minPaymentMinor)';
}


}

/// @nodoc
abstract mixin class _$CardStatementNoteCopyWith<$Res> implements $CardStatementNoteCopyWith<$Res> {
  factory _$CardStatementNoteCopyWith(_CardStatementNote value, $Res Function(_CardStatementNote) _then) = __$CardStatementNoteCopyWithImpl;
@override @useResult
$Res call({
 String accountId, String statementOn, int minPaymentMinor
});




}
/// @nodoc
class __$CardStatementNoteCopyWithImpl<$Res>
    implements _$CardStatementNoteCopyWith<$Res> {
  __$CardStatementNoteCopyWithImpl(this._self, this._then);

  final _CardStatementNote _self;
  final $Res Function(_CardStatementNote) _then;

/// Create a copy of CardStatementNote
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = null,Object? statementOn = null,Object? minPaymentMinor = null,}) {
  return _then(_CardStatementNote(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,statementOn: null == statementOn ? _self.statementOn : statementOn // ignore: cast_nullable_to_non_nullable
as String,minPaymentMinor: null == minPaymentMinor ? _self.minPaymentMinor : minPaymentMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
