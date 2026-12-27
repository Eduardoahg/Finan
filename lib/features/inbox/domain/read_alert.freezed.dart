// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'read_alert.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReadAlert {

 AlertKind get kind; int get amountMinor; String get currencyCode;/// Local date `YYYY-MM-DD`, or null when the alert has no date.
 String? get occurredOn; String? get last4;/// The text names two or more different endings, so [last4] is null.
 bool get mixedLast4; String? get merchant; String? get channel; String? get bankName;/// 0–10 000: how sure the reader is.
 int get confidenceBp;
/// Create a copy of ReadAlert
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadAlertCopyWith<ReadAlert> get copyWith => _$ReadAlertCopyWithImpl<ReadAlert>(this as ReadAlert, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReadAlert;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadAlert&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.occurredOn, _this.occurredOn) || other.occurredOn == _this.occurredOn)&&(identical(other.last4, _this.last4) || other.last4 == _this.last4)&&(identical(other.mixedLast4, _this.mixedLast4) || other.mixedLast4 == _this.mixedLast4)&&(identical(other.merchant, _this.merchant) || other.merchant == _this.merchant)&&(identical(other.channel, _this.channel) || other.channel == _this.channel)&&(identical(other.bankName, _this.bankName) || other.bankName == _this.bankName)&&(identical(other.confidenceBp, _this.confidenceBp) || other.confidenceBp == _this.confidenceBp));
}


@override
int get hashCode {
  final _this = this as ReadAlert;
  return Object.hash(runtimeType,_this.kind,_this.amountMinor,_this.currencyCode,_this.occurredOn,_this.last4,_this.mixedLast4,_this.merchant,_this.channel,_this.bankName,_this.confidenceBp);
}

@override
String toString() {
  final _this = this as ReadAlert;
  return 'ReadAlert(kind: ${_this.kind}, amountMinor: ${_this.amountMinor}, currencyCode: ${_this.currencyCode}, occurredOn: ${_this.occurredOn}, last4: ${_this.last4}, mixedLast4: ${_this.mixedLast4}, merchant: ${_this.merchant}, channel: ${_this.channel}, bankName: ${_this.bankName}, confidenceBp: ${_this.confidenceBp})';
}


}

/// @nodoc
abstract mixin class $ReadAlertCopyWith<$Res>  {
  factory $ReadAlertCopyWith(ReadAlert value, $Res Function(ReadAlert) _then) = _$ReadAlertCopyWithImpl;
@useResult
$Res call({
 AlertKind kind, int amountMinor, String currencyCode, String? occurredOn, String? last4, bool mixedLast4, String? merchant, String? channel, String? bankName, int confidenceBp
});




}
/// @nodoc
class _$ReadAlertCopyWithImpl<$Res>
    implements $ReadAlertCopyWith<$Res> {
  _$ReadAlertCopyWithImpl(this._self, this._then);

  final ReadAlert _self;
  final $Res Function(ReadAlert) _then;

/// Create a copy of ReadAlert
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? amountMinor = null,Object? currencyCode = null,Object? occurredOn = freezed,Object? last4 = freezed,Object? mixedLast4 = null,Object? merchant = freezed,Object? channel = freezed,Object? bankName = freezed,Object? confidenceBp = null,}) {
  return _then(ReadAlert(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AlertKind,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,occurredOn: freezed == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String?,last4: freezed == last4 ? _self.last4 : last4 // ignore: cast_nullable_to_non_nullable
as String?,mixedLast4: null == mixedLast4 ? _self.mixedLast4 : mixedLast4 // ignore: cast_nullable_to_non_nullable
as bool,merchant: freezed == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,confidenceBp: null == confidenceBp ? _self.confidenceBp : confidenceBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ReadAlert].
extension ReadAlertPatterns on ReadAlert {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReadAlert value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReadAlert() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReadAlert value)  $default,){
final _that = this;
switch (_that) {
case _ReadAlert():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReadAlert value)?  $default,){
final _that = this;
switch (_that) {
case _ReadAlert() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AlertKind kind,  int amountMinor,  String currencyCode,  String? occurredOn,  String? last4,  bool mixedLast4,  String? merchant,  String? channel,  String? bankName,  int confidenceBp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReadAlert() when $default != null:
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.last4,_that.mixedLast4,_that.merchant,_that.channel,_that.bankName,_that.confidenceBp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AlertKind kind,  int amountMinor,  String currencyCode,  String? occurredOn,  String? last4,  bool mixedLast4,  String? merchant,  String? channel,  String? bankName,  int confidenceBp)  $default,) {final _that = this;
switch (_that) {
case _ReadAlert():
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.last4,_that.mixedLast4,_that.merchant,_that.channel,_that.bankName,_that.confidenceBp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AlertKind kind,  int amountMinor,  String currencyCode,  String? occurredOn,  String? last4,  bool mixedLast4,  String? merchant,  String? channel,  String? bankName,  int confidenceBp)?  $default,) {final _that = this;
switch (_that) {
case _ReadAlert() when $default != null:
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.last4,_that.mixedLast4,_that.merchant,_that.channel,_that.bankName,_that.confidenceBp);case _:
  return null;

}
}

}

/// @nodoc


class _ReadAlert implements ReadAlert {
  const _ReadAlert({required this.kind, required this.amountMinor, required this.currencyCode, this.occurredOn, this.last4, this.mixedLast4 = false, this.merchant, this.channel, this.bankName, required this.confidenceBp});
  

@override final  AlertKind kind;
@override final  int amountMinor;
@override final  String currencyCode;
/// Local date `YYYY-MM-DD`, or null when the alert has no date.
@override final  String? occurredOn;
@override final  String? last4;
/// The text names two or more different endings, so [last4] is null.
@override@JsonKey() final  bool mixedLast4;
@override final  String? merchant;
@override final  String? channel;
@override final  String? bankName;
/// 0–10 000: how sure the reader is.
@override final  int confidenceBp;

/// Create a copy of ReadAlert
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReadAlertCopyWith<_ReadAlert> get copyWith => __$ReadAlertCopyWithImpl<_ReadAlert>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReadAlert&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.occurredOn, occurredOn) || other.occurredOn == occurredOn)&&(identical(other.last4, last4) || other.last4 == last4)&&(identical(other.mixedLast4, mixedLast4) || other.mixedLast4 == mixedLast4)&&(identical(other.merchant, merchant) || other.merchant == merchant)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.bankName, bankName) || other.bankName == bankName)&&(identical(other.confidenceBp, confidenceBp) || other.confidenceBp == confidenceBp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,amountMinor,currencyCode,occurredOn,last4,mixedLast4,merchant,channel,bankName,confidenceBp);
}

@override
String toString() {
    return 'ReadAlert(kind: $kind, amountMinor: $amountMinor, currencyCode: $currencyCode, occurredOn: $occurredOn, last4: $last4, mixedLast4: $mixedLast4, merchant: $merchant, channel: $channel, bankName: $bankName, confidenceBp: $confidenceBp)';
}


}

/// @nodoc
abstract mixin class _$ReadAlertCopyWith<$Res> implements $ReadAlertCopyWith<$Res> {
  factory _$ReadAlertCopyWith(_ReadAlert value, $Res Function(_ReadAlert) _then) = __$ReadAlertCopyWithImpl;
@override @useResult
$Res call({
 AlertKind kind, int amountMinor, String currencyCode, String? occurredOn, String? last4, bool mixedLast4, String? merchant, String? channel, String? bankName, int confidenceBp
});




}
/// @nodoc
class __$ReadAlertCopyWithImpl<$Res>
    implements _$ReadAlertCopyWith<$Res> {
  __$ReadAlertCopyWithImpl(this._self, this._then);

  final _ReadAlert _self;
  final $Res Function(_ReadAlert) _then;

/// Create a copy of ReadAlert
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? amountMinor = null,Object? currencyCode = null,Object? occurredOn = freezed,Object? last4 = freezed,Object? mixedLast4 = null,Object? merchant = freezed,Object? channel = freezed,Object? bankName = freezed,Object? confidenceBp = null,}) {
  return _then(_ReadAlert(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AlertKind,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,occurredOn: freezed == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String?,last4: freezed == last4 ? _self.last4 : last4 // ignore: cast_nullable_to_non_nullable
as String?,mixedLast4: null == mixedLast4 ? _self.mixedLast4 : mixedLast4 // ignore: cast_nullable_to_non_nullable
as bool,merchant: freezed == merchant ? _self.merchant : merchant // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String?,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,confidenceBp: null == confidenceBp ? _self.confidenceBp : confidenceBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
