// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'income_source.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$IncomeSource {

 String get id; String get name; IncomeSourceKind get kind; String? get defaultPayerId; String? get defaultPayerName; String? get defaultAccountId; String? get defaultCategoryId; String? get notes; bool get isArchived;
/// Create a copy of IncomeSource
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IncomeSourceCopyWith<IncomeSource> get copyWith => _$IncomeSourceCopyWithImpl<IncomeSource>(this as IncomeSource, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as IncomeSource;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IncomeSource&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.defaultPayerId, _this.defaultPayerId) || other.defaultPayerId == _this.defaultPayerId)&&(identical(other.defaultPayerName, _this.defaultPayerName) || other.defaultPayerName == _this.defaultPayerName)&&(identical(other.defaultAccountId, _this.defaultAccountId) || other.defaultAccountId == _this.defaultAccountId)&&(identical(other.defaultCategoryId, _this.defaultCategoryId) || other.defaultCategoryId == _this.defaultCategoryId)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.isArchived, _this.isArchived) || other.isArchived == _this.isArchived));
}


@override
int get hashCode {
  final _this = this as IncomeSource;
  return Object.hash(runtimeType,_this.id,_this.name,_this.kind,_this.defaultPayerId,_this.defaultPayerName,_this.defaultAccountId,_this.defaultCategoryId,_this.notes,_this.isArchived);
}

@override
String toString() {
  final _this = this as IncomeSource;
  return 'IncomeSource(id: ${_this.id}, name: ${_this.name}, kind: ${_this.kind}, defaultPayerId: ${_this.defaultPayerId}, defaultPayerName: ${_this.defaultPayerName}, defaultAccountId: ${_this.defaultAccountId}, defaultCategoryId: ${_this.defaultCategoryId}, notes: ${_this.notes}, isArchived: ${_this.isArchived})';
}


}

/// @nodoc
abstract mixin class $IncomeSourceCopyWith<$Res>  {
  factory $IncomeSourceCopyWith(IncomeSource value, $Res Function(IncomeSource) _then) = _$IncomeSourceCopyWithImpl;
@useResult
$Res call({
 String id, String name, IncomeSourceKind kind, String? defaultPayerId, String? defaultPayerName, String? defaultAccountId, String? defaultCategoryId, String? notes, bool isArchived
});




}
/// @nodoc
class _$IncomeSourceCopyWithImpl<$Res>
    implements $IncomeSourceCopyWith<$Res> {
  _$IncomeSourceCopyWithImpl(this._self, this._then);

  final IncomeSource _self;
  final $Res Function(IncomeSource) _then;

/// Create a copy of IncomeSource
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? defaultPayerId = freezed,Object? defaultPayerName = freezed,Object? defaultAccountId = freezed,Object? defaultCategoryId = freezed,Object? notes = freezed,Object? isArchived = null,}) {
  return _then(IncomeSource(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as IncomeSourceKind,defaultPayerId: freezed == defaultPayerId ? _self.defaultPayerId : defaultPayerId // ignore: cast_nullable_to_non_nullable
as String?,defaultPayerName: freezed == defaultPayerName ? _self.defaultPayerName : defaultPayerName // ignore: cast_nullable_to_non_nullable
as String?,defaultAccountId: freezed == defaultAccountId ? _self.defaultAccountId : defaultAccountId // ignore: cast_nullable_to_non_nullable
as String?,defaultCategoryId: freezed == defaultCategoryId ? _self.defaultCategoryId : defaultCategoryId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,isArchived: null == isArchived ? _self.isArchived : isArchived // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [IncomeSource].
extension IncomeSourcePatterns on IncomeSource {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IncomeSource value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IncomeSource() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IncomeSource value)  $default,){
final _that = this;
switch (_that) {
case _IncomeSource():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IncomeSource value)?  $default,){
final _that = this;
switch (_that) {
case _IncomeSource() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  IncomeSourceKind kind,  String? defaultPayerId,  String? defaultPayerName,  String? defaultAccountId,  String? defaultCategoryId,  String? notes,  bool isArchived)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IncomeSource() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.defaultPayerId,_that.defaultPayerName,_that.defaultAccountId,_that.defaultCategoryId,_that.notes,_that.isArchived);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  IncomeSourceKind kind,  String? defaultPayerId,  String? defaultPayerName,  String? defaultAccountId,  String? defaultCategoryId,  String? notes,  bool isArchived)  $default,) {final _that = this;
switch (_that) {
case _IncomeSource():
return $default(_that.id,_that.name,_that.kind,_that.defaultPayerId,_that.defaultPayerName,_that.defaultAccountId,_that.defaultCategoryId,_that.notes,_that.isArchived);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  IncomeSourceKind kind,  String? defaultPayerId,  String? defaultPayerName,  String? defaultAccountId,  String? defaultCategoryId,  String? notes,  bool isArchived)?  $default,) {final _that = this;
switch (_that) {
case _IncomeSource() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.defaultPayerId,_that.defaultPayerName,_that.defaultAccountId,_that.defaultCategoryId,_that.notes,_that.isArchived);case _:
  return null;

}
}

}

/// @nodoc


class _IncomeSource implements IncomeSource {
  const _IncomeSource({required this.id, required this.name, required this.kind, this.defaultPayerId, this.defaultPayerName, this.defaultAccountId, this.defaultCategoryId, this.notes, this.isArchived = false});
  

@override final  String id;
@override final  String name;
@override final  IncomeSourceKind kind;
@override final  String? defaultPayerId;
@override final  String? defaultPayerName;
@override final  String? defaultAccountId;
@override final  String? defaultCategoryId;
@override final  String? notes;
@override@JsonKey() final  bool isArchived;

/// Create a copy of IncomeSource
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IncomeSourceCopyWith<_IncomeSource> get copyWith => __$IncomeSourceCopyWithImpl<_IncomeSource>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IncomeSource&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.defaultPayerId, defaultPayerId) || other.defaultPayerId == defaultPayerId)&&(identical(other.defaultPayerName, defaultPayerName) || other.defaultPayerName == defaultPayerName)&&(identical(other.defaultAccountId, defaultAccountId) || other.defaultAccountId == defaultAccountId)&&(identical(other.defaultCategoryId, defaultCategoryId) || other.defaultCategoryId == defaultCategoryId)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.isArchived, isArchived) || other.isArchived == isArchived));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,kind,defaultPayerId,defaultPayerName,defaultAccountId,defaultCategoryId,notes,isArchived);
}

@override
String toString() {
    return 'IncomeSource(id: $id, name: $name, kind: $kind, defaultPayerId: $defaultPayerId, defaultPayerName: $defaultPayerName, defaultAccountId: $defaultAccountId, defaultCategoryId: $defaultCategoryId, notes: $notes, isArchived: $isArchived)';
}


}

/// @nodoc
abstract mixin class _$IncomeSourceCopyWith<$Res> implements $IncomeSourceCopyWith<$Res> {
  factory _$IncomeSourceCopyWith(_IncomeSource value, $Res Function(_IncomeSource) _then) = __$IncomeSourceCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, IncomeSourceKind kind, String? defaultPayerId, String? defaultPayerName, String? defaultAccountId, String? defaultCategoryId, String? notes, bool isArchived
});




}
/// @nodoc
class __$IncomeSourceCopyWithImpl<$Res>
    implements _$IncomeSourceCopyWith<$Res> {
  __$IncomeSourceCopyWithImpl(this._self, this._then);

  final _IncomeSource _self;
  final $Res Function(_IncomeSource) _then;

/// Create a copy of IncomeSource
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? defaultPayerId = freezed,Object? defaultPayerName = freezed,Object? defaultAccountId = freezed,Object? defaultCategoryId = freezed,Object? notes = freezed,Object? isArchived = null,}) {
  return _then(_IncomeSource(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as IncomeSourceKind,defaultPayerId: freezed == defaultPayerId ? _self.defaultPayerId : defaultPayerId // ignore: cast_nullable_to_non_nullable
as String?,defaultPayerName: freezed == defaultPayerName ? _self.defaultPayerName : defaultPayerName // ignore: cast_nullable_to_non_nullable
as String?,defaultAccountId: freezed == defaultAccountId ? _self.defaultAccountId : defaultAccountId // ignore: cast_nullable_to_non_nullable
as String?,defaultCategoryId: freezed == defaultCategoryId ? _self.defaultCategoryId : defaultCategoryId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,isArchived: null == isArchived ? _self.isArchived : isArchived // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
