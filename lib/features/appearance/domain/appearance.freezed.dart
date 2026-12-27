// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'appearance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Appearance {

/// Name of the accent color. An unknown one shows as the original.
 String get accent;/// Every section once, in the chosen order.
 List<HomeSection> get sections; Set<HomeSection> get hidden;
/// Create a copy of Appearance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppearanceCopyWith<Appearance> get copyWith => _$AppearanceCopyWithImpl<Appearance>(this as Appearance, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Appearance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Appearance&&(identical(other.accent, _this.accent) || other.accent == _this.accent)&&const DeepCollectionEquality().equals(other.sections, _this.sections)&&const DeepCollectionEquality().equals(other.hidden, _this.hidden));
}


@override
int get hashCode {
  final _this = this as Appearance;
  return Object.hash(runtimeType,_this.accent,const DeepCollectionEquality().hash(_this.sections),const DeepCollectionEquality().hash(_this.hidden));
}

@override
String toString() {
  final _this = this as Appearance;
  return 'Appearance(accent: ${_this.accent}, sections: ${_this.sections}, hidden: ${_this.hidden})';
}


}

/// @nodoc
abstract mixin class $AppearanceCopyWith<$Res>  {
  factory $AppearanceCopyWith(Appearance value, $Res Function(Appearance) _then) = _$AppearanceCopyWithImpl;
@useResult
$Res call({
 String accent, List<HomeSection> sections, Set<HomeSection> hidden
});




}
/// @nodoc
class _$AppearanceCopyWithImpl<$Res>
    implements $AppearanceCopyWith<$Res> {
  _$AppearanceCopyWithImpl(this._self, this._then);

  final Appearance _self;
  final $Res Function(Appearance) _then;

/// Create a copy of Appearance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accent = null,Object? sections = null,Object? hidden = null,}) {
  return _then(Appearance(
accent: null == accent ? _self.accent : accent // ignore: cast_nullable_to_non_nullable
as String,sections: null == sections ? _self.sections : sections // ignore: cast_nullable_to_non_nullable
as List<HomeSection>,hidden: null == hidden ? _self.hidden : hidden // ignore: cast_nullable_to_non_nullable
as Set<HomeSection>,
  ));
}

}


/// Adds pattern-matching-related methods to [Appearance].
extension AppearancePatterns on Appearance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Appearance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Appearance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Appearance value)  $default,){
final _that = this;
switch (_that) {
case _Appearance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Appearance value)?  $default,){
final _that = this;
switch (_that) {
case _Appearance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accent,  List<HomeSection> sections,  Set<HomeSection> hidden)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Appearance() when $default != null:
return $default(_that.accent,_that.sections,_that.hidden);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accent,  List<HomeSection> sections,  Set<HomeSection> hidden)  $default,) {final _that = this;
switch (_that) {
case _Appearance():
return $default(_that.accent,_that.sections,_that.hidden);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accent,  List<HomeSection> sections,  Set<HomeSection> hidden)?  $default,) {final _that = this;
switch (_that) {
case _Appearance() when $default != null:
return $default(_that.accent,_that.sections,_that.hidden);case _:
  return null;

}
}

}

/// @nodoc


class _Appearance extends Appearance {
  const _Appearance({this.accent = 'forest',  List<HomeSection> sections = HomeSection.values,  Set<HomeSection> hidden = const <HomeSection>{}}): _sections = sections,_hidden = hidden,super._();
  

/// Name of the accent color. An unknown one shows as the original.
@override@JsonKey() final  String accent;
/// Every section once, in the chosen order.
 final  List<HomeSection> _sections;
/// Every section once, in the chosen order.
@override@JsonKey() List<HomeSection> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}

 final  Set<HomeSection> _hidden;
@override@JsonKey() Set<HomeSection> get hidden {
  if (_hidden is EqualUnmodifiableSetView) return _hidden;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_hidden);
}


/// Create a copy of Appearance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppearanceCopyWith<_Appearance> get copyWith => __$AppearanceCopyWithImpl<_Appearance>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Appearance&&(identical(other.accent, accent) || other.accent == accent)&&const DeepCollectionEquality().equals(other.sections, _sections)&&const DeepCollectionEquality().equals(other.hidden, _hidden));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accent,const DeepCollectionEquality().hash(_sections),const DeepCollectionEquality().hash(_hidden));
}

@override
String toString() {
    return 'Appearance(accent: $accent, sections: $sections, hidden: $hidden)';
}


}

/// @nodoc
abstract mixin class _$AppearanceCopyWith<$Res> implements $AppearanceCopyWith<$Res> {
  factory _$AppearanceCopyWith(_Appearance value, $Res Function(_Appearance) _then) = __$AppearanceCopyWithImpl;
@override @useResult
$Res call({
 String accent, List<HomeSection> sections, Set<HomeSection> hidden
});




}
/// @nodoc
class __$AppearanceCopyWithImpl<$Res>
    implements _$AppearanceCopyWith<$Res> {
  __$AppearanceCopyWithImpl(this._self, this._then);

  final _Appearance _self;
  final $Res Function(_Appearance) _then;

/// Create a copy of Appearance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accent = null,Object? sections = null,Object? hidden = null,}) {
  return _then(_Appearance(
accent: null == accent ? _self.accent : accent // ignore: cast_nullable_to_non_nullable
as String,sections: null == sections ? _self._sections : sections // ignore: cast_nullable_to_non_nullable
as List<HomeSection>,hidden: null == hidden ? _self._hidden : hidden // ignore: cast_nullable_to_non_nullable
as Set<HomeSection>,
  ));
}


}

// dart format on
