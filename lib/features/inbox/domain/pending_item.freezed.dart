// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pending_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PendingItem {

 String get id; PendingSource get source;/// Null when the stored payload failed validation.
 PendingDraft? get draft; PendingStatus get status; DateTime get createdAt; List<PendingIssue> get issues;
/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingItemCopyWith<PendingItem> get copyWith => _$PendingItemCopyWithImpl<PendingItem>(this as PendingItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PendingItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.draft, _this.draft) || other.draft == _this.draft)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&const DeepCollectionEquality().equals(other.issues, _this.issues));
}


@override
int get hashCode {
  final _this = this as PendingItem;
  return Object.hash(runtimeType,_this.id,_this.source,_this.draft,_this.status,_this.createdAt,const DeepCollectionEquality().hash(_this.issues));
}

@override
String toString() {
  final _this = this as PendingItem;
  return 'PendingItem(id: ${_this.id}, source: ${_this.source}, draft: ${_this.draft}, status: ${_this.status}, createdAt: ${_this.createdAt}, issues: ${_this.issues})';
}


}

/// @nodoc
abstract mixin class $PendingItemCopyWith<$Res>  {
  factory $PendingItemCopyWith(PendingItem value, $Res Function(PendingItem) _then) = _$PendingItemCopyWithImpl;
@useResult
$Res call({
 String id, PendingSource source, PendingDraft? draft, PendingStatus status, DateTime createdAt, List<PendingIssue> issues
});


$PendingDraftCopyWith<$Res>? get draft;

}
/// @nodoc
class _$PendingItemCopyWithImpl<$Res>
    implements $PendingItemCopyWith<$Res> {
  _$PendingItemCopyWithImpl(this._self, this._then);

  final PendingItem _self;
  final $Res Function(PendingItem) _then;

/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? source = null,Object? draft = freezed,Object? status = null,Object? createdAt = null,Object? issues = null,}) {
  return _then(PendingItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as PendingSource,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as PendingDraft?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PendingStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,issues: null == issues ? _self.issues : issues // ignore: cast_nullable_to_non_nullable
as List<PendingIssue>,
  ));
}
/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PendingDraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $PendingDraftCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}
}


/// Adds pattern-matching-related methods to [PendingItem].
extension PendingItemPatterns on PendingItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingItem value)  $default,){
final _that = this;
switch (_that) {
case _PendingItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingItem value)?  $default,){
final _that = this;
switch (_that) {
case _PendingItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  PendingSource source,  PendingDraft? draft,  PendingStatus status,  DateTime createdAt,  List<PendingIssue> issues)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingItem() when $default != null:
return $default(_that.id,_that.source,_that.draft,_that.status,_that.createdAt,_that.issues);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  PendingSource source,  PendingDraft? draft,  PendingStatus status,  DateTime createdAt,  List<PendingIssue> issues)  $default,) {final _that = this;
switch (_that) {
case _PendingItem():
return $default(_that.id,_that.source,_that.draft,_that.status,_that.createdAt,_that.issues);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  PendingSource source,  PendingDraft? draft,  PendingStatus status,  DateTime createdAt,  List<PendingIssue> issues)?  $default,) {final _that = this;
switch (_that) {
case _PendingItem() when $default != null:
return $default(_that.id,_that.source,_that.draft,_that.status,_that.createdAt,_that.issues);case _:
  return null;

}
}

}

/// @nodoc


class _PendingItem extends PendingItem {
  const _PendingItem({required this.id, required this.source, this.draft, required this.status, required this.createdAt, required  List<PendingIssue> issues}): _issues = issues,super._();
  

@override final  String id;
@override final  PendingSource source;
/// Null when the stored payload failed validation.
@override final  PendingDraft? draft;
@override final  PendingStatus status;
@override final  DateTime createdAt;
 final  List<PendingIssue> _issues;
@override List<PendingIssue> get issues {
  if (_issues is EqualUnmodifiableListView) return _issues;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_issues);
}


/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingItemCopyWith<_PendingItem> get copyWith => __$PendingItemCopyWithImpl<_PendingItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingItem&&(identical(other.id, id) || other.id == id)&&(identical(other.source, source) || other.source == source)&&(identical(other.draft, draft) || other.draft == draft)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&const DeepCollectionEquality().equals(other.issues, _issues));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,source,draft,status,createdAt,const DeepCollectionEquality().hash(_issues));
}

@override
String toString() {
    return 'PendingItem(id: $id, source: $source, draft: $draft, status: $status, createdAt: $createdAt, issues: $issues)';
}


}

/// @nodoc
abstract mixin class _$PendingItemCopyWith<$Res> implements $PendingItemCopyWith<$Res> {
  factory _$PendingItemCopyWith(_PendingItem value, $Res Function(_PendingItem) _then) = __$PendingItemCopyWithImpl;
@override @useResult
$Res call({
 String id, PendingSource source, PendingDraft? draft, PendingStatus status, DateTime createdAt, List<PendingIssue> issues
});


@override $PendingDraftCopyWith<$Res>? get draft;

}
/// @nodoc
class __$PendingItemCopyWithImpl<$Res>
    implements _$PendingItemCopyWith<$Res> {
  __$PendingItemCopyWithImpl(this._self, this._then);

  final _PendingItem _self;
  final $Res Function(_PendingItem) _then;

/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? source = null,Object? draft = freezed,Object? status = null,Object? createdAt = null,Object? issues = null,}) {
  return _then(_PendingItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as PendingSource,draft: freezed == draft ? _self.draft : draft // ignore: cast_nullable_to_non_nullable
as PendingDraft?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PendingStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,issues: null == issues ? _self._issues : issues // ignore: cast_nullable_to_non_nullable
as List<PendingIssue>,
  ));
}

/// Create a copy of PendingItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PendingDraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
    return null;
  }

  return $PendingDraftCopyWith<$Res>(_self.draft!, (value) {
    return _then(_self.copyWith(draft: value));
  });
}
}

// dart format on
