// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UpdateFile {

 String get name; int get size;/// SHA-256 of the file, in lowercase hexadecimal.
 String get sha256;
/// Create a copy of UpdateFile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateFileCopyWith<UpdateFile> get copyWith => _$UpdateFileCopyWithImpl<UpdateFile>(this as UpdateFile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UpdateFile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateFile&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.size, _this.size) || other.size == _this.size)&&(identical(other.sha256, _this.sha256) || other.sha256 == _this.sha256));
}


@override
int get hashCode {
  final _this = this as UpdateFile;
  return Object.hash(runtimeType,_this.name,_this.size,_this.sha256);
}

@override
String toString() {
  final _this = this as UpdateFile;
  return 'UpdateFile(name: ${_this.name}, size: ${_this.size}, sha256: ${_this.sha256})';
}


}

/// @nodoc
abstract mixin class $UpdateFileCopyWith<$Res>  {
  factory $UpdateFileCopyWith(UpdateFile value, $Res Function(UpdateFile) _then) = _$UpdateFileCopyWithImpl;
@useResult
$Res call({
 String name, int size, String sha256
});




}
/// @nodoc
class _$UpdateFileCopyWithImpl<$Res>
    implements $UpdateFileCopyWith<$Res> {
  _$UpdateFileCopyWithImpl(this._self, this._then);

  final UpdateFile _self;
  final $Res Function(UpdateFile) _then;

/// Create a copy of UpdateFile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? size = null,Object? sha256 = null,}) {
  return _then(UpdateFile(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateFile].
extension UpdateFilePatterns on UpdateFile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateFile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateFile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateFile value)  $default,){
final _that = this;
switch (_that) {
case _UpdateFile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateFile value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateFile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int size,  String sha256)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateFile() when $default != null:
return $default(_that.name,_that.size,_that.sha256);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int size,  String sha256)  $default,) {final _that = this;
switch (_that) {
case _UpdateFile():
return $default(_that.name,_that.size,_that.sha256);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int size,  String sha256)?  $default,) {final _that = this;
switch (_that) {
case _UpdateFile() when $default != null:
return $default(_that.name,_that.size,_that.sha256);case _:
  return null;

}
}

}

/// @nodoc


class _UpdateFile implements UpdateFile {
  const _UpdateFile({required this.name, required this.size, required this.sha256});
  

@override final  String name;
@override final  int size;
/// SHA-256 of the file, in lowercase hexadecimal.
@override final  String sha256;

/// Create a copy of UpdateFile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateFileCopyWith<_UpdateFile> get copyWith => __$UpdateFileCopyWithImpl<_UpdateFile>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateFile&&(identical(other.name, name) || other.name == name)&&(identical(other.size, size) || other.size == size)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,size,sha256);
}

@override
String toString() {
    return 'UpdateFile(name: $name, size: $size, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class _$UpdateFileCopyWith<$Res> implements $UpdateFileCopyWith<$Res> {
  factory _$UpdateFileCopyWith(_UpdateFile value, $Res Function(_UpdateFile) _then) = __$UpdateFileCopyWithImpl;
@override @useResult
$Res call({
 String name, int size, String sha256
});




}
/// @nodoc
class __$UpdateFileCopyWithImpl<$Res>
    implements _$UpdateFileCopyWith<$Res> {
  __$UpdateFileCopyWithImpl(this._self, this._then);

  final _UpdateFile _self;
  final $Res Function(_UpdateFile) _then;

/// Create a copy of UpdateFile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? size = null,Object? sha256 = null,}) {
  return _then(_UpdateFile(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,size: null == size ? _self.size : size // ignore: cast_nullable_to_non_nullable
as int,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$UpdateInfo {

 ReleaseVersion get version; String get notes; UpdateFile? get file;
/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateInfoCopyWith<UpdateInfo> get copyWith => _$UpdateInfoCopyWithImpl<UpdateInfo>(this as UpdateInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UpdateInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateInfo&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.file, _this.file) || other.file == _this.file));
}


@override
int get hashCode {
  final _this = this as UpdateInfo;
  return Object.hash(runtimeType,_this.version,_this.notes,_this.file);
}

@override
String toString() {
  final _this = this as UpdateInfo;
  return 'UpdateInfo(version: ${_this.version}, notes: ${_this.notes}, file: ${_this.file})';
}


}

/// @nodoc
abstract mixin class $UpdateInfoCopyWith<$Res>  {
  factory $UpdateInfoCopyWith(UpdateInfo value, $Res Function(UpdateInfo) _then) = _$UpdateInfoCopyWithImpl;
@useResult
$Res call({
 ReleaseVersion version, String notes, UpdateFile? file
});


$UpdateFileCopyWith<$Res>? get file;

}
/// @nodoc
class _$UpdateInfoCopyWithImpl<$Res>
    implements $UpdateInfoCopyWith<$Res> {
  _$UpdateInfoCopyWithImpl(this._self, this._then);

  final UpdateInfo _self;
  final $Res Function(UpdateInfo) _then;

/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? notes = null,Object? file = freezed,}) {
  return _then(UpdateInfo(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as ReleaseVersion,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as UpdateFile?,
  ));
}
/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UpdateFileCopyWith<$Res>? get file {
    if (_self.file == null) {
    return null;
  }

  return $UpdateFileCopyWith<$Res>(_self.file!, (value) {
    return _then(_self.copyWith(file: value));
  });
}
}


/// Adds pattern-matching-related methods to [UpdateInfo].
extension UpdateInfoPatterns on UpdateInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateInfo value)  $default,){
final _that = this;
switch (_that) {
case _UpdateInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateInfo value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ReleaseVersion version,  String notes,  UpdateFile? file)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateInfo() when $default != null:
return $default(_that.version,_that.notes,_that.file);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ReleaseVersion version,  String notes,  UpdateFile? file)  $default,) {final _that = this;
switch (_that) {
case _UpdateInfo():
return $default(_that.version,_that.notes,_that.file);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ReleaseVersion version,  String notes,  UpdateFile? file)?  $default,) {final _that = this;
switch (_that) {
case _UpdateInfo() when $default != null:
return $default(_that.version,_that.notes,_that.file);case _:
  return null;

}
}

}

/// @nodoc


class _UpdateInfo implements UpdateInfo {
  const _UpdateInfo({required this.version, required this.notes, this.file});
  

@override final  ReleaseVersion version;
@override final  String notes;
@override final  UpdateFile? file;

/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateInfoCopyWith<_UpdateInfo> get copyWith => __$UpdateInfoCopyWithImpl<_UpdateInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateInfo&&(identical(other.version, version) || other.version == version)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.file, file) || other.file == file));
}


@override
int get hashCode {
    return Object.hash(runtimeType,version,notes,file);
}

@override
String toString() {
    return 'UpdateInfo(version: $version, notes: $notes, file: $file)';
}


}

/// @nodoc
abstract mixin class _$UpdateInfoCopyWith<$Res> implements $UpdateInfoCopyWith<$Res> {
  factory _$UpdateInfoCopyWith(_UpdateInfo value, $Res Function(_UpdateInfo) _then) = __$UpdateInfoCopyWithImpl;
@override @useResult
$Res call({
 ReleaseVersion version, String notes, UpdateFile? file
});


@override $UpdateFileCopyWith<$Res>? get file;

}
/// @nodoc
class __$UpdateInfoCopyWithImpl<$Res>
    implements _$UpdateInfoCopyWith<$Res> {
  __$UpdateInfoCopyWithImpl(this._self, this._then);

  final _UpdateInfo _self;
  final $Res Function(_UpdateInfo) _then;

/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = null,Object? notes = null,Object? file = freezed,}) {
  return _then(_UpdateInfo(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as ReleaseVersion,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as UpdateFile?,
  ));
}

/// Create a copy of UpdateInfo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UpdateFileCopyWith<$Res>? get file {
    if (_self.file == null) {
    return null;
  }

  return $UpdateFileCopyWith<$Res>(_self.file!, (value) {
    return _then(_self.copyWith(file: value));
  });
}
}

// dart format on
