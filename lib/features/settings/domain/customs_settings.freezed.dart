// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'customs_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CustomsSettings {

 int get thresholdUsdMinor; int get itbisBp; int get dutyBp;
/// Create a copy of CustomsSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CustomsSettingsCopyWith<CustomsSettings> get copyWith => _$CustomsSettingsCopyWithImpl<CustomsSettings>(this as CustomsSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CustomsSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CustomsSettings&&(identical(other.thresholdUsdMinor, _this.thresholdUsdMinor) || other.thresholdUsdMinor == _this.thresholdUsdMinor)&&(identical(other.itbisBp, _this.itbisBp) || other.itbisBp == _this.itbisBp)&&(identical(other.dutyBp, _this.dutyBp) || other.dutyBp == _this.dutyBp));
}


@override
int get hashCode {
  final _this = this as CustomsSettings;
  return Object.hash(runtimeType,_this.thresholdUsdMinor,_this.itbisBp,_this.dutyBp);
}

@override
String toString() {
  final _this = this as CustomsSettings;
  return 'CustomsSettings(thresholdUsdMinor: ${_this.thresholdUsdMinor}, itbisBp: ${_this.itbisBp}, dutyBp: ${_this.dutyBp})';
}


}

/// @nodoc
abstract mixin class $CustomsSettingsCopyWith<$Res>  {
  factory $CustomsSettingsCopyWith(CustomsSettings value, $Res Function(CustomsSettings) _then) = _$CustomsSettingsCopyWithImpl;
@useResult
$Res call({
 int thresholdUsdMinor, int itbisBp, int dutyBp
});




}
/// @nodoc
class _$CustomsSettingsCopyWithImpl<$Res>
    implements $CustomsSettingsCopyWith<$Res> {
  _$CustomsSettingsCopyWithImpl(this._self, this._then);

  final CustomsSettings _self;
  final $Res Function(CustomsSettings) _then;

/// Create a copy of CustomsSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? thresholdUsdMinor = null,Object? itbisBp = null,Object? dutyBp = null,}) {
  return _then(CustomsSettings(
thresholdUsdMinor: null == thresholdUsdMinor ? _self.thresholdUsdMinor : thresholdUsdMinor // ignore: cast_nullable_to_non_nullable
as int,itbisBp: null == itbisBp ? _self.itbisBp : itbisBp // ignore: cast_nullable_to_non_nullable
as int,dutyBp: null == dutyBp ? _self.dutyBp : dutyBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CustomsSettings].
extension CustomsSettingsPatterns on CustomsSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CustomsSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CustomsSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CustomsSettings value)  $default,){
final _that = this;
switch (_that) {
case _CustomsSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CustomsSettings value)?  $default,){
final _that = this;
switch (_that) {
case _CustomsSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int thresholdUsdMinor,  int itbisBp,  int dutyBp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CustomsSettings() when $default != null:
return $default(_that.thresholdUsdMinor,_that.itbisBp,_that.dutyBp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int thresholdUsdMinor,  int itbisBp,  int dutyBp)  $default,) {final _that = this;
switch (_that) {
case _CustomsSettings():
return $default(_that.thresholdUsdMinor,_that.itbisBp,_that.dutyBp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int thresholdUsdMinor,  int itbisBp,  int dutyBp)?  $default,) {final _that = this;
switch (_that) {
case _CustomsSettings() when $default != null:
return $default(_that.thresholdUsdMinor,_that.itbisBp,_that.dutyBp);case _:
  return null;

}
}

}

/// @nodoc


class _CustomsSettings implements CustomsSettings {
  const _CustomsSettings({this.thresholdUsdMinor = kDefaultCustomsThresholdUsdMinor, this.itbisBp = kDefaultItbisBp, this.dutyBp = kDefaultDutyBp});
  

@override@JsonKey() final  int thresholdUsdMinor;
@override@JsonKey() final  int itbisBp;
@override@JsonKey() final  int dutyBp;

/// Create a copy of CustomsSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CustomsSettingsCopyWith<_CustomsSettings> get copyWith => __$CustomsSettingsCopyWithImpl<_CustomsSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CustomsSettings&&(identical(other.thresholdUsdMinor, thresholdUsdMinor) || other.thresholdUsdMinor == thresholdUsdMinor)&&(identical(other.itbisBp, itbisBp) || other.itbisBp == itbisBp)&&(identical(other.dutyBp, dutyBp) || other.dutyBp == dutyBp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,thresholdUsdMinor,itbisBp,dutyBp);
}

@override
String toString() {
    return 'CustomsSettings(thresholdUsdMinor: $thresholdUsdMinor, itbisBp: $itbisBp, dutyBp: $dutyBp)';
}


}

/// @nodoc
abstract mixin class _$CustomsSettingsCopyWith<$Res> implements $CustomsSettingsCopyWith<$Res> {
  factory _$CustomsSettingsCopyWith(_CustomsSettings value, $Res Function(_CustomsSettings) _then) = __$CustomsSettingsCopyWithImpl;
@override @useResult
$Res call({
 int thresholdUsdMinor, int itbisBp, int dutyBp
});




}
/// @nodoc
class __$CustomsSettingsCopyWithImpl<$Res>
    implements _$CustomsSettingsCopyWith<$Res> {
  __$CustomsSettingsCopyWithImpl(this._self, this._then);

  final _CustomsSettings _self;
  final $Res Function(_CustomsSettings) _then;

/// Create a copy of CustomsSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? thresholdUsdMinor = null,Object? itbisBp = null,Object? dutyBp = null,}) {
  return _then(_CustomsSettings(
thresholdUsdMinor: null == thresholdUsdMinor ? _self.thresholdUsdMinor : thresholdUsdMinor // ignore: cast_nullable_to_non_nullable
as int,itbisBp: null == itbisBp ? _self.itbisBp : itbisBp // ignore: cast_nullable_to_non_nullable
as int,dutyBp: null == dutyBp ? _self.dutyBp : dutyBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
