// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'counterparty.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Counterparty {

 String get id; String get name; CounterpartyType get type;
/// Create a copy of Counterparty
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CounterpartyCopyWith<Counterparty> get copyWith => _$CounterpartyCopyWithImpl<Counterparty>(this as Counterparty, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Counterparty;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Counterparty&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type));
}


@override
int get hashCode {
  final _this = this as Counterparty;
  return Object.hash(runtimeType,_this.id,_this.name,_this.type);
}

@override
String toString() {
  final _this = this as Counterparty;
  return 'Counterparty(id: ${_this.id}, name: ${_this.name}, type: ${_this.type})';
}


}

/// @nodoc
abstract mixin class $CounterpartyCopyWith<$Res>  {
  factory $CounterpartyCopyWith(Counterparty value, $Res Function(Counterparty) _then) = _$CounterpartyCopyWithImpl;
@useResult
$Res call({
 String id, String name, CounterpartyType type
});




}
/// @nodoc
class _$CounterpartyCopyWithImpl<$Res>
    implements $CounterpartyCopyWith<$Res> {
  _$CounterpartyCopyWithImpl(this._self, this._then);

  final Counterparty _self;
  final $Res Function(Counterparty) _then;

/// Create a copy of Counterparty
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? type = null,}) {
  return _then(Counterparty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CounterpartyType,
  ));
}

}


/// Adds pattern-matching-related methods to [Counterparty].
extension CounterpartyPatterns on Counterparty {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Counterparty value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Counterparty() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Counterparty value)  $default,){
final _that = this;
switch (_that) {
case _Counterparty():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Counterparty value)?  $default,){
final _that = this;
switch (_that) {
case _Counterparty() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  CounterpartyType type)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Counterparty() when $default != null:
return $default(_that.id,_that.name,_that.type);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  CounterpartyType type)  $default,) {final _that = this;
switch (_that) {
case _Counterparty():
return $default(_that.id,_that.name,_that.type);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  CounterpartyType type)?  $default,) {final _that = this;
switch (_that) {
case _Counterparty() when $default != null:
return $default(_that.id,_that.name,_that.type);case _:
  return null;

}
}

}

/// @nodoc


class _Counterparty implements Counterparty {
  const _Counterparty({required this.id, required this.name, required this.type});
  

@override final  String id;
@override final  String name;
@override final  CounterpartyType type;

/// Create a copy of Counterparty
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CounterpartyCopyWith<_Counterparty> get copyWith => __$CounterpartyCopyWithImpl<_Counterparty>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Counterparty&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,type);
}

@override
String toString() {
    return 'Counterparty(id: $id, name: $name, type: $type)';
}


}

/// @nodoc
abstract mixin class _$CounterpartyCopyWith<$Res> implements $CounterpartyCopyWith<$Res> {
  factory _$CounterpartyCopyWith(_Counterparty value, $Res Function(_Counterparty) _then) = __$CounterpartyCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, CounterpartyType type
});




}
/// @nodoc
class __$CounterpartyCopyWithImpl<$Res>
    implements _$CounterpartyCopyWith<$Res> {
  __$CounterpartyCopyWithImpl(this._self, this._then);

  final _Counterparty _self;
  final $Res Function(_Counterparty) _then;

/// Create a copy of Counterparty
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? type = null,}) {
  return _then(_Counterparty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as CounterpartyType,
  ));
}


}

// dart format on
