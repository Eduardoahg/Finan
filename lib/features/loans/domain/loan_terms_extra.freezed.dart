// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'loan_terms_extra.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LoanRateChange {

 String get id; String get loanId; String get effectiveOn; int get rateBp;
/// Create a copy of LoanRateChange
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanRateChangeCopyWith<LoanRateChange> get copyWith => _$LoanRateChangeCopyWithImpl<LoanRateChange>(this as LoanRateChange, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanRateChange;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanRateChange&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.effectiveOn, _this.effectiveOn) || other.effectiveOn == _this.effectiveOn)&&(identical(other.rateBp, _this.rateBp) || other.rateBp == _this.rateBp));
}


@override
int get hashCode {
  final _this = this as LoanRateChange;
  return Object.hash(runtimeType,_this.id,_this.loanId,_this.effectiveOn,_this.rateBp);
}

@override
String toString() {
  final _this = this as LoanRateChange;
  return 'LoanRateChange(id: ${_this.id}, loanId: ${_this.loanId}, effectiveOn: ${_this.effectiveOn}, rateBp: ${_this.rateBp})';
}


}

/// @nodoc
abstract mixin class $LoanRateChangeCopyWith<$Res>  {
  factory $LoanRateChangeCopyWith(LoanRateChange value, $Res Function(LoanRateChange) _then) = _$LoanRateChangeCopyWithImpl;
@useResult
$Res call({
 String id, String loanId, String effectiveOn, int rateBp
});




}
/// @nodoc
class _$LoanRateChangeCopyWithImpl<$Res>
    implements $LoanRateChangeCopyWith<$Res> {
  _$LoanRateChangeCopyWithImpl(this._self, this._then);

  final LoanRateChange _self;
  final $Res Function(LoanRateChange) _then;

/// Create a copy of LoanRateChange
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? loanId = null,Object? effectiveOn = null,Object? rateBp = null,}) {
  return _then(LoanRateChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,rateBp: null == rateBp ? _self.rateBp : rateBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanRateChange].
extension LoanRateChangePatterns on LoanRateChange {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanRateChange value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanRateChange() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanRateChange value)  $default,){
final _that = this;
switch (_that) {
case _LoanRateChange():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanRateChange value)?  $default,){
final _that = this;
switch (_that) {
case _LoanRateChange() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String loanId,  String effectiveOn,  int rateBp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanRateChange() when $default != null:
return $default(_that.id,_that.loanId,_that.effectiveOn,_that.rateBp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String loanId,  String effectiveOn,  int rateBp)  $default,) {final _that = this;
switch (_that) {
case _LoanRateChange():
return $default(_that.id,_that.loanId,_that.effectiveOn,_that.rateBp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String loanId,  String effectiveOn,  int rateBp)?  $default,) {final _that = this;
switch (_that) {
case _LoanRateChange() when $default != null:
return $default(_that.id,_that.loanId,_that.effectiveOn,_that.rateBp);case _:
  return null;

}
}

}

/// @nodoc


class _LoanRateChange implements LoanRateChange {
  const _LoanRateChange({required this.id, required this.loanId, required this.effectiveOn, required this.rateBp});
  

@override final  String id;
@override final  String loanId;
@override final  String effectiveOn;
@override final  int rateBp;

/// Create a copy of LoanRateChange
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanRateChangeCopyWith<_LoanRateChange> get copyWith => __$LoanRateChangeCopyWithImpl<_LoanRateChange>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanRateChange&&(identical(other.id, id) || other.id == id)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.effectiveOn, effectiveOn) || other.effectiveOn == effectiveOn)&&(identical(other.rateBp, rateBp) || other.rateBp == rateBp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,loanId,effectiveOn,rateBp);
}

@override
String toString() {
    return 'LoanRateChange(id: $id, loanId: $loanId, effectiveOn: $effectiveOn, rateBp: $rateBp)';
}


}

/// @nodoc
abstract mixin class _$LoanRateChangeCopyWith<$Res> implements $LoanRateChangeCopyWith<$Res> {
  factory _$LoanRateChangeCopyWith(_LoanRateChange value, $Res Function(_LoanRateChange) _then) = __$LoanRateChangeCopyWithImpl;
@override @useResult
$Res call({
 String id, String loanId, String effectiveOn, int rateBp
});




}
/// @nodoc
class __$LoanRateChangeCopyWithImpl<$Res>
    implements _$LoanRateChangeCopyWith<$Res> {
  __$LoanRateChangeCopyWithImpl(this._self, this._then);

  final _LoanRateChange _self;
  final $Res Function(_LoanRateChange) _then;

/// Create a copy of LoanRateChange
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? loanId = null,Object? effectiveOn = null,Object? rateBp = null,}) {
  return _then(_LoanRateChange(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,rateBp: null == rateBp ? _self.rateBp : rateBp // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$LoanInsurance {

 String get id; String get loanId; InsuranceKind get kind; String? get label; int get amountMinor; String get effectiveOn; String? get endsOn;
/// Create a copy of LoanInsurance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanInsuranceCopyWith<LoanInsurance> get copyWith => _$LoanInsuranceCopyWithImpl<LoanInsurance>(this as LoanInsurance, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanInsurance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanInsurance&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.effectiveOn, _this.effectiveOn) || other.effectiveOn == _this.effectiveOn)&&(identical(other.endsOn, _this.endsOn) || other.endsOn == _this.endsOn));
}


@override
int get hashCode {
  final _this = this as LoanInsurance;
  return Object.hash(runtimeType,_this.id,_this.loanId,_this.kind,_this.label,_this.amountMinor,_this.effectiveOn,_this.endsOn);
}

@override
String toString() {
  final _this = this as LoanInsurance;
  return 'LoanInsurance(id: ${_this.id}, loanId: ${_this.loanId}, kind: ${_this.kind}, label: ${_this.label}, amountMinor: ${_this.amountMinor}, effectiveOn: ${_this.effectiveOn}, endsOn: ${_this.endsOn})';
}


}

/// @nodoc
abstract mixin class $LoanInsuranceCopyWith<$Res>  {
  factory $LoanInsuranceCopyWith(LoanInsurance value, $Res Function(LoanInsurance) _then) = _$LoanInsuranceCopyWithImpl;
@useResult
$Res call({
 String id, String loanId, InsuranceKind kind, String? label, int amountMinor, String effectiveOn, String? endsOn
});




}
/// @nodoc
class _$LoanInsuranceCopyWithImpl<$Res>
    implements $LoanInsuranceCopyWith<$Res> {
  _$LoanInsuranceCopyWithImpl(this._self, this._then);

  final LoanInsurance _self;
  final $Res Function(LoanInsurance) _then;

/// Create a copy of LoanInsurance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? loanId = null,Object? kind = null,Object? label = freezed,Object? amountMinor = null,Object? effectiveOn = null,Object? endsOn = freezed,}) {
  return _then(LoanInsurance(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InsuranceKind,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanInsurance].
extension LoanInsurancePatterns on LoanInsurance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanInsurance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanInsurance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanInsurance value)  $default,){
final _that = this;
switch (_that) {
case _LoanInsurance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanInsurance value)?  $default,){
final _that = this;
switch (_that) {
case _LoanInsurance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String loanId,  InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanInsurance() when $default != null:
return $default(_that.id,_that.loanId,_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String loanId,  InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)  $default,) {final _that = this;
switch (_that) {
case _LoanInsurance():
return $default(_that.id,_that.loanId,_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String loanId,  InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)?  $default,) {final _that = this;
switch (_that) {
case _LoanInsurance() when $default != null:
return $default(_that.id,_that.loanId,_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
  return null;

}
}

}

/// @nodoc


class _LoanInsurance implements LoanInsurance {
  const _LoanInsurance({required this.id, required this.loanId, required this.kind, this.label, required this.amountMinor, required this.effectiveOn, this.endsOn});
  

@override final  String id;
@override final  String loanId;
@override final  InsuranceKind kind;
@override final  String? label;
@override final  int amountMinor;
@override final  String effectiveOn;
@override final  String? endsOn;

/// Create a copy of LoanInsurance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanInsuranceCopyWith<_LoanInsurance> get copyWith => __$LoanInsuranceCopyWithImpl<_LoanInsurance>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanInsurance&&(identical(other.id, id) || other.id == id)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.effectiveOn, effectiveOn) || other.effectiveOn == effectiveOn)&&(identical(other.endsOn, endsOn) || other.endsOn == endsOn));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,loanId,kind,label,amountMinor,effectiveOn,endsOn);
}

@override
String toString() {
    return 'LoanInsurance(id: $id, loanId: $loanId, kind: $kind, label: $label, amountMinor: $amountMinor, effectiveOn: $effectiveOn, endsOn: $endsOn)';
}


}

/// @nodoc
abstract mixin class _$LoanInsuranceCopyWith<$Res> implements $LoanInsuranceCopyWith<$Res> {
  factory _$LoanInsuranceCopyWith(_LoanInsurance value, $Res Function(_LoanInsurance) _then) = __$LoanInsuranceCopyWithImpl;
@override @useResult
$Res call({
 String id, String loanId, InsuranceKind kind, String? label, int amountMinor, String effectiveOn, String? endsOn
});




}
/// @nodoc
class __$LoanInsuranceCopyWithImpl<$Res>
    implements _$LoanInsuranceCopyWith<$Res> {
  __$LoanInsuranceCopyWithImpl(this._self, this._then);

  final _LoanInsurance _self;
  final $Res Function(_LoanInsurance) _then;

/// Create a copy of LoanInsurance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? loanId = null,Object? kind = null,Object? label = freezed,Object? amountMinor = null,Object? effectiveOn = null,Object? endsOn = freezed,}) {
  return _then(_LoanInsurance(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InsuranceKind,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$LoanInsuranceDraft {

 InsuranceKind get kind; String? get label; int get amountMinor; String get effectiveOn;/// Exclusive end date of a policy that already ended (null: open).
 String? get endsOn;
/// Create a copy of LoanInsuranceDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanInsuranceDraftCopyWith<LoanInsuranceDraft> get copyWith => _$LoanInsuranceDraftCopyWithImpl<LoanInsuranceDraft>(this as LoanInsuranceDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanInsuranceDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanInsuranceDraft&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.effectiveOn, _this.effectiveOn) || other.effectiveOn == _this.effectiveOn)&&(identical(other.endsOn, _this.endsOn) || other.endsOn == _this.endsOn));
}


@override
int get hashCode {
  final _this = this as LoanInsuranceDraft;
  return Object.hash(runtimeType,_this.kind,_this.label,_this.amountMinor,_this.effectiveOn,_this.endsOn);
}

@override
String toString() {
  final _this = this as LoanInsuranceDraft;
  return 'LoanInsuranceDraft(kind: ${_this.kind}, label: ${_this.label}, amountMinor: ${_this.amountMinor}, effectiveOn: ${_this.effectiveOn}, endsOn: ${_this.endsOn})';
}


}

/// @nodoc
abstract mixin class $LoanInsuranceDraftCopyWith<$Res>  {
  factory $LoanInsuranceDraftCopyWith(LoanInsuranceDraft value, $Res Function(LoanInsuranceDraft) _then) = _$LoanInsuranceDraftCopyWithImpl;
@useResult
$Res call({
 InsuranceKind kind, String? label, int amountMinor, String effectiveOn, String? endsOn
});




}
/// @nodoc
class _$LoanInsuranceDraftCopyWithImpl<$Res>
    implements $LoanInsuranceDraftCopyWith<$Res> {
  _$LoanInsuranceDraftCopyWithImpl(this._self, this._then);

  final LoanInsuranceDraft _self;
  final $Res Function(LoanInsuranceDraft) _then;

/// Create a copy of LoanInsuranceDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? label = freezed,Object? amountMinor = null,Object? effectiveOn = null,Object? endsOn = freezed,}) {
  return _then(LoanInsuranceDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InsuranceKind,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanInsuranceDraft].
extension LoanInsuranceDraftPatterns on LoanInsuranceDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanInsuranceDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanInsuranceDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanInsuranceDraft value)  $default,){
final _that = this;
switch (_that) {
case _LoanInsuranceDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanInsuranceDraft value)?  $default,){
final _that = this;
switch (_that) {
case _LoanInsuranceDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanInsuranceDraft() when $default != null:
return $default(_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)  $default,) {final _that = this;
switch (_that) {
case _LoanInsuranceDraft():
return $default(_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( InsuranceKind kind,  String? label,  int amountMinor,  String effectiveOn,  String? endsOn)?  $default,) {final _that = this;
switch (_that) {
case _LoanInsuranceDraft() when $default != null:
return $default(_that.kind,_that.label,_that.amountMinor,_that.effectiveOn,_that.endsOn);case _:
  return null;

}
}

}

/// @nodoc


class _LoanInsuranceDraft implements LoanInsuranceDraft {
  const _LoanInsuranceDraft({required this.kind, this.label, required this.amountMinor, required this.effectiveOn, this.endsOn});
  

@override final  InsuranceKind kind;
@override final  String? label;
@override final  int amountMinor;
@override final  String effectiveOn;
/// Exclusive end date of a policy that already ended (null: open).
@override final  String? endsOn;

/// Create a copy of LoanInsuranceDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanInsuranceDraftCopyWith<_LoanInsuranceDraft> get copyWith => __$LoanInsuranceDraftCopyWithImpl<_LoanInsuranceDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanInsuranceDraft&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.effectiveOn, effectiveOn) || other.effectiveOn == effectiveOn)&&(identical(other.endsOn, endsOn) || other.endsOn == endsOn));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,label,amountMinor,effectiveOn,endsOn);
}

@override
String toString() {
    return 'LoanInsuranceDraft(kind: $kind, label: $label, amountMinor: $amountMinor, effectiveOn: $effectiveOn, endsOn: $endsOn)';
}


}

/// @nodoc
abstract mixin class _$LoanInsuranceDraftCopyWith<$Res> implements $LoanInsuranceDraftCopyWith<$Res> {
  factory _$LoanInsuranceDraftCopyWith(_LoanInsuranceDraft value, $Res Function(_LoanInsuranceDraft) _then) = __$LoanInsuranceDraftCopyWithImpl;
@override @useResult
$Res call({
 InsuranceKind kind, String? label, int amountMinor, String effectiveOn, String? endsOn
});




}
/// @nodoc
class __$LoanInsuranceDraftCopyWithImpl<$Res>
    implements _$LoanInsuranceDraftCopyWith<$Res> {
  __$LoanInsuranceDraftCopyWithImpl(this._self, this._then);

  final _LoanInsuranceDraft _self;
  final $Res Function(_LoanInsuranceDraft) _then;

/// Create a copy of LoanInsuranceDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? label = freezed,Object? amountMinor = null,Object? effectiveOn = null,Object? endsOn = freezed,}) {
  return _then(_LoanInsuranceDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as InsuranceKind,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$LoanGuarantee {

 String get id; String get loanId; String get accountId; int get amountMinor;
/// Create a copy of LoanGuarantee
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanGuaranteeCopyWith<LoanGuarantee> get copyWith => _$LoanGuaranteeCopyWithImpl<LoanGuarantee>(this as LoanGuarantee, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanGuarantee;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanGuarantee&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor));
}


@override
int get hashCode {
  final _this = this as LoanGuarantee;
  return Object.hash(runtimeType,_this.id,_this.loanId,_this.accountId,_this.amountMinor);
}

@override
String toString() {
  final _this = this as LoanGuarantee;
  return 'LoanGuarantee(id: ${_this.id}, loanId: ${_this.loanId}, accountId: ${_this.accountId}, amountMinor: ${_this.amountMinor})';
}


}

/// @nodoc
abstract mixin class $LoanGuaranteeCopyWith<$Res>  {
  factory $LoanGuaranteeCopyWith(LoanGuarantee value, $Res Function(LoanGuarantee) _then) = _$LoanGuaranteeCopyWithImpl;
@useResult
$Res call({
 String id, String loanId, String accountId, int amountMinor
});




}
/// @nodoc
class _$LoanGuaranteeCopyWithImpl<$Res>
    implements $LoanGuaranteeCopyWith<$Res> {
  _$LoanGuaranteeCopyWithImpl(this._self, this._then);

  final LoanGuarantee _self;
  final $Res Function(LoanGuarantee) _then;

/// Create a copy of LoanGuarantee
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? loanId = null,Object? accountId = null,Object? amountMinor = null,}) {
  return _then(LoanGuarantee(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanGuarantee].
extension LoanGuaranteePatterns on LoanGuarantee {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanGuarantee value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanGuarantee() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanGuarantee value)  $default,){
final _that = this;
switch (_that) {
case _LoanGuarantee():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanGuarantee value)?  $default,){
final _that = this;
switch (_that) {
case _LoanGuarantee() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String loanId,  String accountId,  int amountMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanGuarantee() when $default != null:
return $default(_that.id,_that.loanId,_that.accountId,_that.amountMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String loanId,  String accountId,  int amountMinor)  $default,) {final _that = this;
switch (_that) {
case _LoanGuarantee():
return $default(_that.id,_that.loanId,_that.accountId,_that.amountMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String loanId,  String accountId,  int amountMinor)?  $default,) {final _that = this;
switch (_that) {
case _LoanGuarantee() when $default != null:
return $default(_that.id,_that.loanId,_that.accountId,_that.amountMinor);case _:
  return null;

}
}

}

/// @nodoc


class _LoanGuarantee implements LoanGuarantee {
  const _LoanGuarantee({required this.id, required this.loanId, required this.accountId, required this.amountMinor});
  

@override final  String id;
@override final  String loanId;
@override final  String accountId;
@override final  int amountMinor;

/// Create a copy of LoanGuarantee
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanGuaranteeCopyWith<_LoanGuarantee> get copyWith => __$LoanGuaranteeCopyWithImpl<_LoanGuarantee>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanGuarantee&&(identical(other.id, id) || other.id == id)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,loanId,accountId,amountMinor);
}

@override
String toString() {
    return 'LoanGuarantee(id: $id, loanId: $loanId, accountId: $accountId, amountMinor: $amountMinor)';
}


}

/// @nodoc
abstract mixin class _$LoanGuaranteeCopyWith<$Res> implements $LoanGuaranteeCopyWith<$Res> {
  factory _$LoanGuaranteeCopyWith(_LoanGuarantee value, $Res Function(_LoanGuarantee) _then) = __$LoanGuaranteeCopyWithImpl;
@override @useResult
$Res call({
 String id, String loanId, String accountId, int amountMinor
});




}
/// @nodoc
class __$LoanGuaranteeCopyWithImpl<$Res>
    implements _$LoanGuaranteeCopyWith<$Res> {
  __$LoanGuaranteeCopyWithImpl(this._self, this._then);

  final _LoanGuarantee _self;
  final $Res Function(_LoanGuarantee) _then;

/// Create a copy of LoanGuarantee
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? loanId = null,Object? accountId = null,Object? amountMinor = null,}) {
  return _then(_LoanGuarantee(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$LoanGuaranteeDraft {

 String get accountId; int get amountMinor;
/// Create a copy of LoanGuaranteeDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanGuaranteeDraftCopyWith<LoanGuaranteeDraft> get copyWith => _$LoanGuaranteeDraftCopyWithImpl<LoanGuaranteeDraft>(this as LoanGuaranteeDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanGuaranteeDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanGuaranteeDraft&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor));
}


@override
int get hashCode {
  final _this = this as LoanGuaranteeDraft;
  return Object.hash(runtimeType,_this.accountId,_this.amountMinor);
}

@override
String toString() {
  final _this = this as LoanGuaranteeDraft;
  return 'LoanGuaranteeDraft(accountId: ${_this.accountId}, amountMinor: ${_this.amountMinor})';
}


}

/// @nodoc
abstract mixin class $LoanGuaranteeDraftCopyWith<$Res>  {
  factory $LoanGuaranteeDraftCopyWith(LoanGuaranteeDraft value, $Res Function(LoanGuaranteeDraft) _then) = _$LoanGuaranteeDraftCopyWithImpl;
@useResult
$Res call({
 String accountId, int amountMinor
});




}
/// @nodoc
class _$LoanGuaranteeDraftCopyWithImpl<$Res>
    implements $LoanGuaranteeDraftCopyWith<$Res> {
  _$LoanGuaranteeDraftCopyWithImpl(this._self, this._then);

  final LoanGuaranteeDraft _self;
  final $Res Function(LoanGuaranteeDraft) _then;

/// Create a copy of LoanGuaranteeDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = null,Object? amountMinor = null,}) {
  return _then(LoanGuaranteeDraft(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanGuaranteeDraft].
extension LoanGuaranteeDraftPatterns on LoanGuaranteeDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanGuaranteeDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanGuaranteeDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanGuaranteeDraft value)  $default,){
final _that = this;
switch (_that) {
case _LoanGuaranteeDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanGuaranteeDraft value)?  $default,){
final _that = this;
switch (_that) {
case _LoanGuaranteeDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String accountId,  int amountMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanGuaranteeDraft() when $default != null:
return $default(_that.accountId,_that.amountMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String accountId,  int amountMinor)  $default,) {final _that = this;
switch (_that) {
case _LoanGuaranteeDraft():
return $default(_that.accountId,_that.amountMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String accountId,  int amountMinor)?  $default,) {final _that = this;
switch (_that) {
case _LoanGuaranteeDraft() when $default != null:
return $default(_that.accountId,_that.amountMinor);case _:
  return null;

}
}

}

/// @nodoc


class _LoanGuaranteeDraft implements LoanGuaranteeDraft {
  const _LoanGuaranteeDraft({required this.accountId, required this.amountMinor});
  

@override final  String accountId;
@override final  int amountMinor;

/// Create a copy of LoanGuaranteeDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanGuaranteeDraftCopyWith<_LoanGuaranteeDraft> get copyWith => __$LoanGuaranteeDraftCopyWithImpl<_LoanGuaranteeDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanGuaranteeDraft&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,accountId,amountMinor);
}

@override
String toString() {
    return 'LoanGuaranteeDraft(accountId: $accountId, amountMinor: $amountMinor)';
}


}

/// @nodoc
abstract mixin class _$LoanGuaranteeDraftCopyWith<$Res> implements $LoanGuaranteeDraftCopyWith<$Res> {
  factory _$LoanGuaranteeDraftCopyWith(_LoanGuaranteeDraft value, $Res Function(_LoanGuaranteeDraft) _then) = __$LoanGuaranteeDraftCopyWithImpl;
@override @useResult
$Res call({
 String accountId, int amountMinor
});




}
/// @nodoc
class __$LoanGuaranteeDraftCopyWithImpl<$Res>
    implements _$LoanGuaranteeDraftCopyWith<$Res> {
  __$LoanGuaranteeDraftCopyWithImpl(this._self, this._then);

  final _LoanGuaranteeDraft _self;
  final $Res Function(_LoanGuaranteeDraft) _then;

/// Create a copy of LoanGuaranteeDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = null,Object? amountMinor = null,}) {
  return _then(_LoanGuaranteeDraft(
accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
