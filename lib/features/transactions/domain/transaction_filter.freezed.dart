// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_filter.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TransactionFilter {

 DateTime? get from; DateTime? get to; Set<TransactionKind> get kinds; Set<String> get accountIds;/// Selecting a parent category also matches its subcategories.
 Set<String> get categoryIds; Set<String> get incomeSourceIds; Set<String> get tags; String? get counterparty; int? get minBaseMinor; int? get maxBaseMinor; String get text;
/// Create a copy of TransactionFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionFilterCopyWith<TransactionFilter> get copyWith => _$TransactionFilterCopyWithImpl<TransactionFilter>(this as TransactionFilter, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionFilter;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionFilter&&(identical(other.from, _this.from) || other.from == _this.from)&&(identical(other.to, _this.to) || other.to == _this.to)&&const DeepCollectionEquality().equals(other.kinds, _this.kinds)&&const DeepCollectionEquality().equals(other.accountIds, _this.accountIds)&&const DeepCollectionEquality().equals(other.categoryIds, _this.categoryIds)&&const DeepCollectionEquality().equals(other.incomeSourceIds, _this.incomeSourceIds)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.counterparty, _this.counterparty) || other.counterparty == _this.counterparty)&&(identical(other.minBaseMinor, _this.minBaseMinor) || other.minBaseMinor == _this.minBaseMinor)&&(identical(other.maxBaseMinor, _this.maxBaseMinor) || other.maxBaseMinor == _this.maxBaseMinor)&&(identical(other.text, _this.text) || other.text == _this.text));
}


@override
int get hashCode {
  final _this = this as TransactionFilter;
  return Object.hash(runtimeType,_this.from,_this.to,const DeepCollectionEquality().hash(_this.kinds),const DeepCollectionEquality().hash(_this.accountIds),const DeepCollectionEquality().hash(_this.categoryIds),const DeepCollectionEquality().hash(_this.incomeSourceIds),const DeepCollectionEquality().hash(_this.tags),_this.counterparty,_this.minBaseMinor,_this.maxBaseMinor,_this.text);
}

@override
String toString() {
  final _this = this as TransactionFilter;
  return 'TransactionFilter(from: ${_this.from}, to: ${_this.to}, kinds: ${_this.kinds}, accountIds: ${_this.accountIds}, categoryIds: ${_this.categoryIds}, incomeSourceIds: ${_this.incomeSourceIds}, tags: ${_this.tags}, counterparty: ${_this.counterparty}, minBaseMinor: ${_this.minBaseMinor}, maxBaseMinor: ${_this.maxBaseMinor}, text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $TransactionFilterCopyWith<$Res>  {
  factory $TransactionFilterCopyWith(TransactionFilter value, $Res Function(TransactionFilter) _then) = _$TransactionFilterCopyWithImpl;
@useResult
$Res call({
 DateTime? from, DateTime? to, Set<TransactionKind> kinds, Set<String> accountIds, Set<String> categoryIds, Set<String> incomeSourceIds, Set<String> tags, String? counterparty, int? minBaseMinor, int? maxBaseMinor, String text
});




}
/// @nodoc
class _$TransactionFilterCopyWithImpl<$Res>
    implements $TransactionFilterCopyWith<$Res> {
  _$TransactionFilterCopyWithImpl(this._self, this._then);

  final TransactionFilter _self;
  final $Res Function(TransactionFilter) _then;

/// Create a copy of TransactionFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? from = freezed,Object? to = freezed,Object? kinds = null,Object? accountIds = null,Object? categoryIds = null,Object? incomeSourceIds = null,Object? tags = null,Object? counterparty = freezed,Object? minBaseMinor = freezed,Object? maxBaseMinor = freezed,Object? text = null,}) {
  return _then(TransactionFilter(
from: freezed == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as DateTime?,to: freezed == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as DateTime?,kinds: null == kinds ? _self.kinds : kinds // ignore: cast_nullable_to_non_nullable
as Set<TransactionKind>,accountIds: null == accountIds ? _self.accountIds : accountIds // ignore: cast_nullable_to_non_nullable
as Set<String>,categoryIds: null == categoryIds ? _self.categoryIds : categoryIds // ignore: cast_nullable_to_non_nullable
as Set<String>,incomeSourceIds: null == incomeSourceIds ? _self.incomeSourceIds : incomeSourceIds // ignore: cast_nullable_to_non_nullable
as Set<String>,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as Set<String>,counterparty: freezed == counterparty ? _self.counterparty : counterparty // ignore: cast_nullable_to_non_nullable
as String?,minBaseMinor: freezed == minBaseMinor ? _self.minBaseMinor : minBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,maxBaseMinor: freezed == maxBaseMinor ? _self.maxBaseMinor : maxBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionFilter].
extension TransactionFilterPatterns on TransactionFilter {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionFilter value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionFilter() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionFilter value)  $default,){
final _that = this;
switch (_that) {
case _TransactionFilter():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionFilter value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionFilter() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime? from,  DateTime? to,  Set<TransactionKind> kinds,  Set<String> accountIds,  Set<String> categoryIds,  Set<String> incomeSourceIds,  Set<String> tags,  String? counterparty,  int? minBaseMinor,  int? maxBaseMinor,  String text)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionFilter() when $default != null:
return $default(_that.from,_that.to,_that.kinds,_that.accountIds,_that.categoryIds,_that.incomeSourceIds,_that.tags,_that.counterparty,_that.minBaseMinor,_that.maxBaseMinor,_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime? from,  DateTime? to,  Set<TransactionKind> kinds,  Set<String> accountIds,  Set<String> categoryIds,  Set<String> incomeSourceIds,  Set<String> tags,  String? counterparty,  int? minBaseMinor,  int? maxBaseMinor,  String text)  $default,) {final _that = this;
switch (_that) {
case _TransactionFilter():
return $default(_that.from,_that.to,_that.kinds,_that.accountIds,_that.categoryIds,_that.incomeSourceIds,_that.tags,_that.counterparty,_that.minBaseMinor,_that.maxBaseMinor,_that.text);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime? from,  DateTime? to,  Set<TransactionKind> kinds,  Set<String> accountIds,  Set<String> categoryIds,  Set<String> incomeSourceIds,  Set<String> tags,  String? counterparty,  int? minBaseMinor,  int? maxBaseMinor,  String text)?  $default,) {final _that = this;
switch (_that) {
case _TransactionFilter() when $default != null:
return $default(_that.from,_that.to,_that.kinds,_that.accountIds,_that.categoryIds,_that.incomeSourceIds,_that.tags,_that.counterparty,_that.minBaseMinor,_that.maxBaseMinor,_that.text);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionFilter extends TransactionFilter {
  const _TransactionFilter({this.from, this.to,  Set<TransactionKind> kinds = const <TransactionKind>{},  Set<String> accountIds = const <String>{},  Set<String> categoryIds = const <String>{},  Set<String> incomeSourceIds = const <String>{},  Set<String> tags = const <String>{}, this.counterparty, this.minBaseMinor, this.maxBaseMinor, this.text = ''}): _kinds = kinds,_accountIds = accountIds,_categoryIds = categoryIds,_incomeSourceIds = incomeSourceIds,_tags = tags,super._();
  

@override final  DateTime? from;
@override final  DateTime? to;
 final  Set<TransactionKind> _kinds;
@override@JsonKey() Set<TransactionKind> get kinds {
  if (_kinds is EqualUnmodifiableSetView) return _kinds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_kinds);
}

 final  Set<String> _accountIds;
@override@JsonKey() Set<String> get accountIds {
  if (_accountIds is EqualUnmodifiableSetView) return _accountIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_accountIds);
}

/// Selecting a parent category also matches its subcategories.
 final  Set<String> _categoryIds;
/// Selecting a parent category also matches its subcategories.
@override@JsonKey() Set<String> get categoryIds {
  if (_categoryIds is EqualUnmodifiableSetView) return _categoryIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_categoryIds);
}

 final  Set<String> _incomeSourceIds;
@override@JsonKey() Set<String> get incomeSourceIds {
  if (_incomeSourceIds is EqualUnmodifiableSetView) return _incomeSourceIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_incomeSourceIds);
}

 final  Set<String> _tags;
@override@JsonKey() Set<String> get tags {
  if (_tags is EqualUnmodifiableSetView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_tags);
}

@override final  String? counterparty;
@override final  int? minBaseMinor;
@override final  int? maxBaseMinor;
@override@JsonKey() final  String text;

/// Create a copy of TransactionFilter
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionFilterCopyWith<_TransactionFilter> get copyWith => __$TransactionFilterCopyWithImpl<_TransactionFilter>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionFilter&&(identical(other.from, from) || other.from == from)&&(identical(other.to, to) || other.to == to)&&const DeepCollectionEquality().equals(other.kinds, _kinds)&&const DeepCollectionEquality().equals(other.accountIds, _accountIds)&&const DeepCollectionEquality().equals(other.categoryIds, _categoryIds)&&const DeepCollectionEquality().equals(other.incomeSourceIds, _incomeSourceIds)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.counterparty, counterparty) || other.counterparty == counterparty)&&(identical(other.minBaseMinor, minBaseMinor) || other.minBaseMinor == minBaseMinor)&&(identical(other.maxBaseMinor, maxBaseMinor) || other.maxBaseMinor == maxBaseMinor)&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,from,to,const DeepCollectionEquality().hash(_kinds),const DeepCollectionEquality().hash(_accountIds),const DeepCollectionEquality().hash(_categoryIds),const DeepCollectionEquality().hash(_incomeSourceIds),const DeepCollectionEquality().hash(_tags),counterparty,minBaseMinor,maxBaseMinor,text);
}

@override
String toString() {
    return 'TransactionFilter(from: $from, to: $to, kinds: $kinds, accountIds: $accountIds, categoryIds: $categoryIds, incomeSourceIds: $incomeSourceIds, tags: $tags, counterparty: $counterparty, minBaseMinor: $minBaseMinor, maxBaseMinor: $maxBaseMinor, text: $text)';
}


}

/// @nodoc
abstract mixin class _$TransactionFilterCopyWith<$Res> implements $TransactionFilterCopyWith<$Res> {
  factory _$TransactionFilterCopyWith(_TransactionFilter value, $Res Function(_TransactionFilter) _then) = __$TransactionFilterCopyWithImpl;
@override @useResult
$Res call({
 DateTime? from, DateTime? to, Set<TransactionKind> kinds, Set<String> accountIds, Set<String> categoryIds, Set<String> incomeSourceIds, Set<String> tags, String? counterparty, int? minBaseMinor, int? maxBaseMinor, String text
});




}
/// @nodoc
class __$TransactionFilterCopyWithImpl<$Res>
    implements _$TransactionFilterCopyWith<$Res> {
  __$TransactionFilterCopyWithImpl(this._self, this._then);

  final _TransactionFilter _self;
  final $Res Function(_TransactionFilter) _then;

/// Create a copy of TransactionFilter
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? from = freezed,Object? to = freezed,Object? kinds = null,Object? accountIds = null,Object? categoryIds = null,Object? incomeSourceIds = null,Object? tags = null,Object? counterparty = freezed,Object? minBaseMinor = freezed,Object? maxBaseMinor = freezed,Object? text = null,}) {
  return _then(_TransactionFilter(
from: freezed == from ? _self.from : from // ignore: cast_nullable_to_non_nullable
as DateTime?,to: freezed == to ? _self.to : to // ignore: cast_nullable_to_non_nullable
as DateTime?,kinds: null == kinds ? _self._kinds : kinds // ignore: cast_nullable_to_non_nullable
as Set<TransactionKind>,accountIds: null == accountIds ? _self._accountIds : accountIds // ignore: cast_nullable_to_non_nullable
as Set<String>,categoryIds: null == categoryIds ? _self._categoryIds : categoryIds // ignore: cast_nullable_to_non_nullable
as Set<String>,incomeSourceIds: null == incomeSourceIds ? _self._incomeSourceIds : incomeSourceIds // ignore: cast_nullable_to_non_nullable
as Set<String>,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as Set<String>,counterparty: freezed == counterparty ? _self.counterparty : counterparty // ignore: cast_nullable_to_non_nullable
as String?,minBaseMinor: freezed == minBaseMinor ? _self.minBaseMinor : minBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,maxBaseMinor: freezed == maxBaseMinor ? _self.maxBaseMinor : maxBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
