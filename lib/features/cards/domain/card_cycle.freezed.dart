// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'card_cycle.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CardCycleView {

 String get accountId; DateTime get lastStatementOn; DateTime get nextStatementOn;/// Null when the card has no payment day.
 DateTime? get dueOn;/// Card balance (negative = debt) including transactions up to and on
/// [lastStatementOn].
 int get balanceAtStatementMinor; int get spentSinceStatementMinor;/// Debt of the closed statement still unpaid (never negative).
 int get dueFromStatementMinor;/// Minimum payment the user noted for the last statement.
 int? get minPaymentMinor;
/// Create a copy of CardCycleView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CardCycleViewCopyWith<CardCycleView> get copyWith => _$CardCycleViewCopyWithImpl<CardCycleView>(this as CardCycleView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CardCycleView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CardCycleView&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.lastStatementOn, _this.lastStatementOn) || other.lastStatementOn == _this.lastStatementOn)&&(identical(other.nextStatementOn, _this.nextStatementOn) || other.nextStatementOn == _this.nextStatementOn)&&(identical(other.dueOn, _this.dueOn) || other.dueOn == _this.dueOn)&&(identical(other.balanceAtStatementMinor, _this.balanceAtStatementMinor) || other.balanceAtStatementMinor == _this.balanceAtStatementMinor)&&(identical(other.spentSinceStatementMinor, _this.spentSinceStatementMinor) || other.spentSinceStatementMinor == _this.spentSinceStatementMinor)&&(identical(other.dueFromStatementMinor, _this.dueFromStatementMinor) || other.dueFromStatementMinor == _this.dueFromStatementMinor)&&(identical(other.minPaymentMinor, _this.minPaymentMinor) || other.minPaymentMinor == _this.minPaymentMinor));
}


@override
int get hashCode {
  final _this = this as CardCycleView;
  return Object.hash(runtimeType,_this.accountId,_this.lastStatementOn,_this.nextStatementOn,_this.dueOn,_this.balanceAtStatementMinor,_this.spentSinceStatementMinor,_this.dueFromStatementMinor,_this.minPaymentMinor);
}

@override
String toString() {
  final _this = this as CardCycleView;
  return 'CardCycleView(accountId: ${_this.accountId}, lastStatementOn: ${_this.lastStatementOn}, nextStatementOn: ${_this.nextStatementOn}, dueOn: ${_this.dueOn}, balanceAtStatementMinor: ${_this.balanceAtStatementMinor}, spentSinceStatementMinor: ${_this.spentSinceStatementMinor}, dueFromStatementMinor: ${_this.dueFromStatementMinor}, minPaymentMinor: ${_this.minPaymentMinor})';
}


}

/// @nodoc
abstract mixin class $CardCycleViewCopyWith<$Res>  {
  factory $CardCycleViewCopyWith(CardCycleView value, $Res Function(CardCycleView) _then) = _$CardCycleViewCopyWithImpl;
@useResult
$Res call({
 String accountId, DateTime lastStatementOn, DateTime nextStatementOn, DateTime? dueOn, int balanceAtStatementMinor, int spentSinceStatementMinor, int dueFromStatementMinor, int? minPaymentMinor
});




}
/// @nodoc
class _$CardCycleViewCopyWithImpl<$Res>
    implements $CardCycleViewCopyWith<$Res> {
  _$CardCycleViewCopyWithImpl(this._self, this._then);

  final CardCycleView _self;
  final $Res Function(CardCycleView) _then;

/// Create a copy of CardCycleView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = null,Object? lastStatementOn = null,Object? nextStatementOn = null,Object? dueOn = freezed,Object? balanceAtStatementMinor = null,Object? spentSinceStatementMinor = null,Object? dueFromStatementMinor = null,Object? minPaymentMinor = freezed,}) {
  return _then(CardCycleView(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,lastStatementOn: null == lastStatementOn ? _self.lastStatementOn : lastStatementOn // ignore: cast_nullable_to_non_nullable
as DateTime,nextStatementOn: null == nextStatementOn ? _self.nextStatementOn : nextStatementOn // ignore: cast_nullable_to_non_nullable
as DateTime,dueOn: freezed == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as DateTime?,balanceAtStatementMinor: null == balanceAtStatementMinor ? _self.balanceAtStatementMinor : balanceAtStatementMinor // ignore: cast_nullable_to_non_nullable
as int,spentSinceStatementMinor: null == spentSinceStatementMinor ? _self.spentSinceStatementMinor : spentSinceStatementMinor // ignore: cast_nullable_to_non_nullable
as int,dueFromStatementMinor: null == dueFromStatementMinor ? _self.dueFromStatementMinor : dueFromStatementMinor // ignore: cast_nullable_to_non_nullable
as int,minPaymentMinor: freezed == minPaymentMinor ? _self.minPaymentMinor : minPaymentMinor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [CardCycleView].
extension CardCycleViewPatterns on CardCycleView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CardCycleView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CardCycleView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CardCycleView value)  $default,){
final _that = this;
switch (_that) {
case _CardCycleView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CardCycleView value)?  $default,){
final _that = this;
switch (_that) {
case _CardCycleView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accountId,  DateTime lastStatementOn,  DateTime nextStatementOn,  DateTime? dueOn,  int balanceAtStatementMinor,  int spentSinceStatementMinor,  int dueFromStatementMinor,  int? minPaymentMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CardCycleView() when $default != null:
return $default(_that.accountId,_that.lastStatementOn,_that.nextStatementOn,_that.dueOn,_that.balanceAtStatementMinor,_that.spentSinceStatementMinor,_that.dueFromStatementMinor,_that.minPaymentMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accountId,  DateTime lastStatementOn,  DateTime nextStatementOn,  DateTime? dueOn,  int balanceAtStatementMinor,  int spentSinceStatementMinor,  int dueFromStatementMinor,  int? minPaymentMinor)  $default,) {final _that = this;
switch (_that) {
case _CardCycleView():
return $default(_that.accountId,_that.lastStatementOn,_that.nextStatementOn,_that.dueOn,_that.balanceAtStatementMinor,_that.spentSinceStatementMinor,_that.dueFromStatementMinor,_that.minPaymentMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accountId,  DateTime lastStatementOn,  DateTime nextStatementOn,  DateTime? dueOn,  int balanceAtStatementMinor,  int spentSinceStatementMinor,  int dueFromStatementMinor,  int? minPaymentMinor)?  $default,) {final _that = this;
switch (_that) {
case _CardCycleView() when $default != null:
return $default(_that.accountId,_that.lastStatementOn,_that.nextStatementOn,_that.dueOn,_that.balanceAtStatementMinor,_that.spentSinceStatementMinor,_that.dueFromStatementMinor,_that.minPaymentMinor);case _:
  return null;

}
}

}

/// @nodoc


class _CardCycleView implements CardCycleView {
  const _CardCycleView({required this.accountId, required this.lastStatementOn, required this.nextStatementOn, required this.dueOn, required this.balanceAtStatementMinor, required this.spentSinceStatementMinor, required this.dueFromStatementMinor, this.minPaymentMinor});
  

@override final  String accountId;
@override final  DateTime lastStatementOn;
@override final  DateTime nextStatementOn;
/// Null when the card has no payment day.
@override final  DateTime? dueOn;
/// Card balance (negative = debt) including transactions up to and on
/// [lastStatementOn].
@override final  int balanceAtStatementMinor;
@override final  int spentSinceStatementMinor;
/// Debt of the closed statement still unpaid (never negative).
@override final  int dueFromStatementMinor;
/// Minimum payment the user noted for the last statement.
@override final  int? minPaymentMinor;

/// Create a copy of CardCycleView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CardCycleViewCopyWith<_CardCycleView> get copyWith => __$CardCycleViewCopyWithImpl<_CardCycleView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CardCycleView&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.lastStatementOn, lastStatementOn) || other.lastStatementOn == lastStatementOn)&&(identical(other.nextStatementOn, nextStatementOn) || other.nextStatementOn == nextStatementOn)&&(identical(other.dueOn, dueOn) || other.dueOn == dueOn)&&(identical(other.balanceAtStatementMinor, balanceAtStatementMinor) || other.balanceAtStatementMinor == balanceAtStatementMinor)&&(identical(other.spentSinceStatementMinor, spentSinceStatementMinor) || other.spentSinceStatementMinor == spentSinceStatementMinor)&&(identical(other.dueFromStatementMinor, dueFromStatementMinor) || other.dueFromStatementMinor == dueFromStatementMinor)&&(identical(other.minPaymentMinor, minPaymentMinor) || other.minPaymentMinor == minPaymentMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accountId,lastStatementOn,nextStatementOn,dueOn,balanceAtStatementMinor,spentSinceStatementMinor,dueFromStatementMinor,minPaymentMinor);
}

@override
String toString() {
    return 'CardCycleView(accountId: $accountId, lastStatementOn: $lastStatementOn, nextStatementOn: $nextStatementOn, dueOn: $dueOn, balanceAtStatementMinor: $balanceAtStatementMinor, spentSinceStatementMinor: $spentSinceStatementMinor, dueFromStatementMinor: $dueFromStatementMinor, minPaymentMinor: $minPaymentMinor)';
}


}

/// @nodoc
abstract mixin class _$CardCycleViewCopyWith<$Res> implements $CardCycleViewCopyWith<$Res> {
  factory _$CardCycleViewCopyWith(_CardCycleView value, $Res Function(_CardCycleView) _then) = __$CardCycleViewCopyWithImpl;
@override @useResult
$Res call({
 String accountId, DateTime lastStatementOn, DateTime nextStatementOn, DateTime? dueOn, int balanceAtStatementMinor, int spentSinceStatementMinor, int dueFromStatementMinor, int? minPaymentMinor
});




}
/// @nodoc
class __$CardCycleViewCopyWithImpl<$Res>
    implements _$CardCycleViewCopyWith<$Res> {
  __$CardCycleViewCopyWithImpl(this._self, this._then);

  final _CardCycleView _self;
  final $Res Function(_CardCycleView) _then;

/// Create a copy of CardCycleView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = null,Object? lastStatementOn = null,Object? nextStatementOn = null,Object? dueOn = freezed,Object? balanceAtStatementMinor = null,Object? spentSinceStatementMinor = null,Object? dueFromStatementMinor = null,Object? minPaymentMinor = freezed,}) {
  return _then(_CardCycleView(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,lastStatementOn: null == lastStatementOn ? _self.lastStatementOn : lastStatementOn // ignore: cast_nullable_to_non_nullable
as DateTime,nextStatementOn: null == nextStatementOn ? _self.nextStatementOn : nextStatementOn // ignore: cast_nullable_to_non_nullable
as DateTime,dueOn: freezed == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as DateTime?,balanceAtStatementMinor: null == balanceAtStatementMinor ? _self.balanceAtStatementMinor : balanceAtStatementMinor // ignore: cast_nullable_to_non_nullable
as int,spentSinceStatementMinor: null == spentSinceStatementMinor ? _self.spentSinceStatementMinor : spentSinceStatementMinor // ignore: cast_nullable_to_non_nullable
as int,dueFromStatementMinor: null == dueFromStatementMinor ? _self.dueFromStatementMinor : dueFromStatementMinor // ignore: cast_nullable_to_non_nullable
as int,minPaymentMinor: freezed == minPaymentMinor ? _self.minPaymentMinor : minPaymentMinor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
