// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'courier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Courier {

 String get id; String get name; String get currencyCode; int get perLbMinor; int get fixedFeeMinor;
/// Create a copy of Courier
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CourierCopyWith<Courier> get copyWith => _$CourierCopyWithImpl<Courier>(this as Courier, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Courier;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Courier&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.perLbMinor, _this.perLbMinor) || other.perLbMinor == _this.perLbMinor)&&(identical(other.fixedFeeMinor, _this.fixedFeeMinor) || other.fixedFeeMinor == _this.fixedFeeMinor));
}


@override
int get hashCode {
  final _this = this as Courier;
  return Object.hash(runtimeType,_this.id,_this.name,_this.currencyCode,_this.perLbMinor,_this.fixedFeeMinor);
}

@override
String toString() {
  final _this = this as Courier;
  return 'Courier(id: ${_this.id}, name: ${_this.name}, currencyCode: ${_this.currencyCode}, perLbMinor: ${_this.perLbMinor}, fixedFeeMinor: ${_this.fixedFeeMinor})';
}


}

/// @nodoc
abstract mixin class $CourierCopyWith<$Res>  {
  factory $CourierCopyWith(Courier value, $Res Function(Courier) _then) = _$CourierCopyWithImpl;
@useResult
$Res call({
 String id, String name, String currencyCode, int perLbMinor, int fixedFeeMinor
});




}
/// @nodoc
class _$CourierCopyWithImpl<$Res>
    implements $CourierCopyWith<$Res> {
  _$CourierCopyWithImpl(this._self, this._then);

  final Courier _self;
  final $Res Function(Courier) _then;

/// Create a copy of Courier
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? currencyCode = null,Object? perLbMinor = null,Object? fixedFeeMinor = null,}) {
  return _then(Courier(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,perLbMinor: null == perLbMinor ? _self.perLbMinor : perLbMinor // ignore: cast_nullable_to_non_nullable
as int,fixedFeeMinor: null == fixedFeeMinor ? _self.fixedFeeMinor : fixedFeeMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Courier].
extension CourierPatterns on Courier {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Courier value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Courier() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Courier value)  $default,){
final _that = this;
switch (_that) {
case _Courier():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Courier value)?  $default,){
final _that = this;
switch (_that) {
case _Courier() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String currencyCode,  int perLbMinor,  int fixedFeeMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Courier() when $default != null:
return $default(_that.id,_that.name,_that.currencyCode,_that.perLbMinor,_that.fixedFeeMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String currencyCode,  int perLbMinor,  int fixedFeeMinor)  $default,) {final _that = this;
switch (_that) {
case _Courier():
return $default(_that.id,_that.name,_that.currencyCode,_that.perLbMinor,_that.fixedFeeMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String currencyCode,  int perLbMinor,  int fixedFeeMinor)?  $default,) {final _that = this;
switch (_that) {
case _Courier() when $default != null:
return $default(_that.id,_that.name,_that.currencyCode,_that.perLbMinor,_that.fixedFeeMinor);case _:
  return null;

}
}

}

/// @nodoc


class _Courier implements Courier {
  const _Courier({required this.id, required this.name, required this.currencyCode, required this.perLbMinor, required this.fixedFeeMinor});
  

@override final  String id;
@override final  String name;
@override final  String currencyCode;
@override final  int perLbMinor;
@override final  int fixedFeeMinor;

/// Create a copy of Courier
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CourierCopyWith<_Courier> get copyWith => __$CourierCopyWithImpl<_Courier>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Courier&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.perLbMinor, perLbMinor) || other.perLbMinor == perLbMinor)&&(identical(other.fixedFeeMinor, fixedFeeMinor) || other.fixedFeeMinor == fixedFeeMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,currencyCode,perLbMinor,fixedFeeMinor);
}

@override
String toString() {
    return 'Courier(id: $id, name: $name, currencyCode: $currencyCode, perLbMinor: $perLbMinor, fixedFeeMinor: $fixedFeeMinor)';
}


}

/// @nodoc
abstract mixin class _$CourierCopyWith<$Res> implements $CourierCopyWith<$Res> {
  factory _$CourierCopyWith(_Courier value, $Res Function(_Courier) _then) = __$CourierCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String currencyCode, int perLbMinor, int fixedFeeMinor
});




}
/// @nodoc
class __$CourierCopyWithImpl<$Res>
    implements _$CourierCopyWith<$Res> {
  __$CourierCopyWithImpl(this._self, this._then);

  final _Courier _self;
  final $Res Function(_Courier) _then;

/// Create a copy of Courier
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? currencyCode = null,Object? perLbMinor = null,Object? fixedFeeMinor = null,}) {
  return _then(_Courier(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,perLbMinor: null == perLbMinor ? _self.perLbMinor : perLbMinor // ignore: cast_nullable_to_non_nullable
as int,fixedFeeMinor: null == fixedFeeMinor ? _self.fixedFeeMinor : fixedFeeMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
