// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'savings_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SavingsRate {

 String get id; String get accountId; int get rateBp; String get effectiveOn;
/// Create a copy of SavingsRate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavingsRateCopyWith<SavingsRate> get copyWith => _$SavingsRateCopyWithImpl<SavingsRate>(this as SavingsRate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavingsRate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavingsRate&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.rateBp, _this.rateBp) || other.rateBp == _this.rateBp)&&(identical(other.effectiveOn, _this.effectiveOn) || other.effectiveOn == _this.effectiveOn));
}


@override
int get hashCode {
  final _this = this as SavingsRate;
  return Object.hash(runtimeType,_this.id,_this.accountId,_this.rateBp,_this.effectiveOn);
}

@override
String toString() {
  final _this = this as SavingsRate;
  return 'SavingsRate(id: ${_this.id}, accountId: ${_this.accountId}, rateBp: ${_this.rateBp}, effectiveOn: ${_this.effectiveOn})';
}


}

/// @nodoc
abstract mixin class $SavingsRateCopyWith<$Res>  {
  factory $SavingsRateCopyWith(SavingsRate value, $Res Function(SavingsRate) _then) = _$SavingsRateCopyWithImpl;
@useResult
$Res call({
 String id, String accountId, int rateBp, String effectiveOn
});




}
/// @nodoc
class _$SavingsRateCopyWithImpl<$Res>
    implements $SavingsRateCopyWith<$Res> {
  _$SavingsRateCopyWithImpl(this._self, this._then);

  final SavingsRate _self;
  final $Res Function(SavingsRate) _then;

/// Create a copy of SavingsRate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? accountId = null,Object? rateBp = null,Object? effectiveOn = null,}) {
  return _then(SavingsRate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,rateBp: null == rateBp ? _self.rateBp : rateBp // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SavingsRate].
extension SavingsRatePatterns on SavingsRate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavingsRate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavingsRate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavingsRate value)  $default,){
final _that = this;
switch (_that) {
case _SavingsRate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavingsRate value)?  $default,){
final _that = this;
switch (_that) {
case _SavingsRate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String accountId,  int rateBp,  String effectiveOn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavingsRate() when $default != null:
return $default(_that.id,_that.accountId,_that.rateBp,_that.effectiveOn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String accountId,  int rateBp,  String effectiveOn)  $default,) {final _that = this;
switch (_that) {
case _SavingsRate():
return $default(_that.id,_that.accountId,_that.rateBp,_that.effectiveOn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String accountId,  int rateBp,  String effectiveOn)?  $default,) {final _that = this;
switch (_that) {
case _SavingsRate() when $default != null:
return $default(_that.id,_that.accountId,_that.rateBp,_that.effectiveOn);case _:
  return null;

}
}

}

/// @nodoc


class _SavingsRate implements SavingsRate {
  const _SavingsRate({required this.id, required this.accountId, required this.rateBp, required this.effectiveOn});
  

@override final  String id;
@override final  String accountId;
@override final  int rateBp;
@override final  String effectiveOn;

/// Create a copy of SavingsRate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavingsRateCopyWith<_SavingsRate> get copyWith => __$SavingsRateCopyWithImpl<_SavingsRate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavingsRate&&(identical(other.id, id) || other.id == id)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.rateBp, rateBp) || other.rateBp == rateBp)&&(identical(other.effectiveOn, effectiveOn) || other.effectiveOn == effectiveOn));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,accountId,rateBp,effectiveOn);
}

@override
String toString() {
    return 'SavingsRate(id: $id, accountId: $accountId, rateBp: $rateBp, effectiveOn: $effectiveOn)';
}


}

/// @nodoc
abstract mixin class _$SavingsRateCopyWith<$Res> implements $SavingsRateCopyWith<$Res> {
  factory _$SavingsRateCopyWith(_SavingsRate value, $Res Function(_SavingsRate) _then) = __$SavingsRateCopyWithImpl;
@override @useResult
$Res call({
 String id, String accountId, int rateBp, String effectiveOn
});




}
/// @nodoc
class __$SavingsRateCopyWithImpl<$Res>
    implements _$SavingsRateCopyWith<$Res> {
  __$SavingsRateCopyWithImpl(this._self, this._then);

  final _SavingsRate _self;
  final $Res Function(_SavingsRate) _then;

/// Create a copy of SavingsRate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? accountId = null,Object? rateBp = null,Object? effectiveOn = null,}) {
  return _then(_SavingsRate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,rateBp: null == rateBp ? _self.rateBp : rateBp // ignore: cast_nullable_to_non_nullable
as int,effectiveOn: null == effectiveOn ? _self.effectiveOn : effectiveOn // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$SavingsProfile {

 String get id; String get accountId; SavingsInstitution get institution; SavingsKind get kind; Compounding get compounding; int get dayCount; int get withholdingBp; String? get lockedUntil; String? get startOn; int? get termMonths; String? get maturityOn; bool? get autoRenew; CertificatePayout? get payout; String? get payoutAccountId; int? get earlyPenaltyBp;
/// Create a copy of SavingsProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavingsProfileCopyWith<SavingsProfile> get copyWith => _$SavingsProfileCopyWithImpl<SavingsProfile>(this as SavingsProfile, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavingsProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavingsProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.institution, _this.institution) || other.institution == _this.institution)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.compounding, _this.compounding) || other.compounding == _this.compounding)&&(identical(other.dayCount, _this.dayCount) || other.dayCount == _this.dayCount)&&(identical(other.withholdingBp, _this.withholdingBp) || other.withholdingBp == _this.withholdingBp)&&(identical(other.lockedUntil, _this.lockedUntil) || other.lockedUntil == _this.lockedUntil)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.termMonths, _this.termMonths) || other.termMonths == _this.termMonths)&&(identical(other.maturityOn, _this.maturityOn) || other.maturityOn == _this.maturityOn)&&(identical(other.autoRenew, _this.autoRenew) || other.autoRenew == _this.autoRenew)&&(identical(other.payout, _this.payout) || other.payout == _this.payout)&&(identical(other.payoutAccountId, _this.payoutAccountId) || other.payoutAccountId == _this.payoutAccountId)&&(identical(other.earlyPenaltyBp, _this.earlyPenaltyBp) || other.earlyPenaltyBp == _this.earlyPenaltyBp));
}


@override
int get hashCode {
  final _this = this as SavingsProfile;
  return Object.hash(runtimeType,_this.id,_this.accountId,_this.institution,_this.kind,_this.compounding,_this.dayCount,_this.withholdingBp,_this.lockedUntil,_this.startOn,_this.termMonths,_this.maturityOn,_this.autoRenew,_this.payout,_this.payoutAccountId,_this.earlyPenaltyBp);
}

@override
String toString() {
  final _this = this as SavingsProfile;
  return 'SavingsProfile(id: ${_this.id}, accountId: ${_this.accountId}, institution: ${_this.institution}, kind: ${_this.kind}, compounding: ${_this.compounding}, dayCount: ${_this.dayCount}, withholdingBp: ${_this.withholdingBp}, lockedUntil: ${_this.lockedUntil}, startOn: ${_this.startOn}, termMonths: ${_this.termMonths}, maturityOn: ${_this.maturityOn}, autoRenew: ${_this.autoRenew}, payout: ${_this.payout}, payoutAccountId: ${_this.payoutAccountId}, earlyPenaltyBp: ${_this.earlyPenaltyBp})';
}


}

/// @nodoc
abstract mixin class $SavingsProfileCopyWith<$Res>  {
  factory $SavingsProfileCopyWith(SavingsProfile value, $Res Function(SavingsProfile) _then) = _$SavingsProfileCopyWithImpl;
@useResult
$Res call({
 String id, String accountId, SavingsInstitution institution, SavingsKind kind, Compounding compounding, int dayCount, int withholdingBp, String? lockedUntil, String? startOn, int? termMonths, String? maturityOn, bool? autoRenew, CertificatePayout? payout, String? payoutAccountId, int? earlyPenaltyBp
});




}
/// @nodoc
class _$SavingsProfileCopyWithImpl<$Res>
    implements $SavingsProfileCopyWith<$Res> {
  _$SavingsProfileCopyWithImpl(this._self, this._then);

  final SavingsProfile _self;
  final $Res Function(SavingsProfile) _then;

/// Create a copy of SavingsProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? accountId = null,Object? institution = null,Object? kind = null,Object? compounding = null,Object? dayCount = null,Object? withholdingBp = null,Object? lockedUntil = freezed,Object? startOn = freezed,Object? termMonths = freezed,Object? maturityOn = freezed,Object? autoRenew = freezed,Object? payout = freezed,Object? payoutAccountId = freezed,Object? earlyPenaltyBp = freezed,}) {
  return _then(SavingsProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,institution: null == institution ? _self.institution : institution // ignore: cast_nullable_to_non_nullable
as SavingsInstitution,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SavingsKind,compounding: null == compounding ? _self.compounding : compounding // ignore: cast_nullable_to_non_nullable
as Compounding,dayCount: null == dayCount ? _self.dayCount : dayCount // ignore: cast_nullable_to_non_nullable
as int,withholdingBp: null == withholdingBp ? _self.withholdingBp : withholdingBp // ignore: cast_nullable_to_non_nullable
as int,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as String?,startOn: freezed == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String?,termMonths: freezed == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int?,maturityOn: freezed == maturityOn ? _self.maturityOn : maturityOn // ignore: cast_nullable_to_non_nullable
as String?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as CertificatePayout?,payoutAccountId: freezed == payoutAccountId ? _self.payoutAccountId : payoutAccountId // ignore: cast_nullable_to_non_nullable
as String?,earlyPenaltyBp: freezed == earlyPenaltyBp ? _self.earlyPenaltyBp : earlyPenaltyBp // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [SavingsProfile].
extension SavingsProfilePatterns on SavingsProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavingsProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavingsProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavingsProfile value)  $default,){
final _that = this;
switch (_that) {
case _SavingsProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavingsProfile value)?  $default,){
final _that = this;
switch (_that) {
case _SavingsProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  String? maturityOn,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavingsProfile() when $default != null:
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.maturityOn,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  String? maturityOn,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp)  $default,) {final _that = this;
switch (_that) {
case _SavingsProfile():
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.maturityOn,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  String? maturityOn,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp)?  $default,) {final _that = this;
switch (_that) {
case _SavingsProfile() when $default != null:
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.maturityOn,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp);case _:
  return null;

}
}

}

/// @nodoc


class _SavingsProfile implements SavingsProfile {
  const _SavingsProfile({required this.id, required this.accountId, required this.institution, required this.kind, required this.compounding, this.dayCount = 360, this.withholdingBp = 1000, this.lockedUntil, this.startOn, this.termMonths, this.maturityOn, this.autoRenew, this.payout, this.payoutAccountId, this.earlyPenaltyBp});
  

@override final  String id;
@override final  String accountId;
@override final  SavingsInstitution institution;
@override final  SavingsKind kind;
@override final  Compounding compounding;
@override@JsonKey() final  int dayCount;
@override@JsonKey() final  int withholdingBp;
@override final  String? lockedUntil;
@override final  String? startOn;
@override final  int? termMonths;
@override final  String? maturityOn;
@override final  bool? autoRenew;
@override final  CertificatePayout? payout;
@override final  String? payoutAccountId;
@override final  int? earlyPenaltyBp;

/// Create a copy of SavingsProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavingsProfileCopyWith<_SavingsProfile> get copyWith => __$SavingsProfileCopyWithImpl<_SavingsProfile>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavingsProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.institution, institution) || other.institution == institution)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.compounding, compounding) || other.compounding == compounding)&&(identical(other.dayCount, dayCount) || other.dayCount == dayCount)&&(identical(other.withholdingBp, withholdingBp) || other.withholdingBp == withholdingBp)&&(identical(other.lockedUntil, lockedUntil) || other.lockedUntil == lockedUntil)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.termMonths, termMonths) || other.termMonths == termMonths)&&(identical(other.maturityOn, maturityOn) || other.maturityOn == maturityOn)&&(identical(other.autoRenew, autoRenew) || other.autoRenew == autoRenew)&&(identical(other.payout, payout) || other.payout == payout)&&(identical(other.payoutAccountId, payoutAccountId) || other.payoutAccountId == payoutAccountId)&&(identical(other.earlyPenaltyBp, earlyPenaltyBp) || other.earlyPenaltyBp == earlyPenaltyBp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,accountId,institution,kind,compounding,dayCount,withholdingBp,lockedUntil,startOn,termMonths,maturityOn,autoRenew,payout,payoutAccountId,earlyPenaltyBp);
}

@override
String toString() {
    return 'SavingsProfile(id: $id, accountId: $accountId, institution: $institution, kind: $kind, compounding: $compounding, dayCount: $dayCount, withholdingBp: $withholdingBp, lockedUntil: $lockedUntil, startOn: $startOn, termMonths: $termMonths, maturityOn: $maturityOn, autoRenew: $autoRenew, payout: $payout, payoutAccountId: $payoutAccountId, earlyPenaltyBp: $earlyPenaltyBp)';
}


}

/// @nodoc
abstract mixin class _$SavingsProfileCopyWith<$Res> implements $SavingsProfileCopyWith<$Res> {
  factory _$SavingsProfileCopyWith(_SavingsProfile value, $Res Function(_SavingsProfile) _then) = __$SavingsProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String accountId, SavingsInstitution institution, SavingsKind kind, Compounding compounding, int dayCount, int withholdingBp, String? lockedUntil, String? startOn, int? termMonths, String? maturityOn, bool? autoRenew, CertificatePayout? payout, String? payoutAccountId, int? earlyPenaltyBp
});




}
/// @nodoc
class __$SavingsProfileCopyWithImpl<$Res>
    implements _$SavingsProfileCopyWith<$Res> {
  __$SavingsProfileCopyWithImpl(this._self, this._then);

  final _SavingsProfile _self;
  final $Res Function(_SavingsProfile) _then;

/// Create a copy of SavingsProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? accountId = null,Object? institution = null,Object? kind = null,Object? compounding = null,Object? dayCount = null,Object? withholdingBp = null,Object? lockedUntil = freezed,Object? startOn = freezed,Object? termMonths = freezed,Object? maturityOn = freezed,Object? autoRenew = freezed,Object? payout = freezed,Object? payoutAccountId = freezed,Object? earlyPenaltyBp = freezed,}) {
  return _then(_SavingsProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,institution: null == institution ? _self.institution : institution // ignore: cast_nullable_to_non_nullable
as SavingsInstitution,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SavingsKind,compounding: null == compounding ? _self.compounding : compounding // ignore: cast_nullable_to_non_nullable
as Compounding,dayCount: null == dayCount ? _self.dayCount : dayCount // ignore: cast_nullable_to_non_nullable
as int,withholdingBp: null == withholdingBp ? _self.withholdingBp : withholdingBp // ignore: cast_nullable_to_non_nullable
as int,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as String?,startOn: freezed == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String?,termMonths: freezed == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int?,maturityOn: freezed == maturityOn ? _self.maturityOn : maturityOn // ignore: cast_nullable_to_non_nullable
as String?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as CertificatePayout?,payoutAccountId: freezed == payoutAccountId ? _self.payoutAccountId : payoutAccountId // ignore: cast_nullable_to_non_nullable
as String?,earlyPenaltyBp: freezed == earlyPenaltyBp ? _self.earlyPenaltyBp : earlyPenaltyBp // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$SavingsProfileDraft {

 String? get id; String get accountId; SavingsInstitution get institution; SavingsKind get kind; Compounding get compounding; int get dayCount; int get withholdingBp; String? get lockedUntil; String? get startOn; int? get termMonths; bool? get autoRenew; CertificatePayout? get payout; String? get payoutAccountId; int? get earlyPenaltyBp; int get initialRateBp; String get initialRateFrom;
/// Create a copy of SavingsProfileDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavingsProfileDraftCopyWith<SavingsProfileDraft> get copyWith => _$SavingsProfileDraftCopyWithImpl<SavingsProfileDraft>(this as SavingsProfileDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavingsProfileDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavingsProfileDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.institution, _this.institution) || other.institution == _this.institution)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.compounding, _this.compounding) || other.compounding == _this.compounding)&&(identical(other.dayCount, _this.dayCount) || other.dayCount == _this.dayCount)&&(identical(other.withholdingBp, _this.withholdingBp) || other.withholdingBp == _this.withholdingBp)&&(identical(other.lockedUntil, _this.lockedUntil) || other.lockedUntil == _this.lockedUntil)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.termMonths, _this.termMonths) || other.termMonths == _this.termMonths)&&(identical(other.autoRenew, _this.autoRenew) || other.autoRenew == _this.autoRenew)&&(identical(other.payout, _this.payout) || other.payout == _this.payout)&&(identical(other.payoutAccountId, _this.payoutAccountId) || other.payoutAccountId == _this.payoutAccountId)&&(identical(other.earlyPenaltyBp, _this.earlyPenaltyBp) || other.earlyPenaltyBp == _this.earlyPenaltyBp)&&(identical(other.initialRateBp, _this.initialRateBp) || other.initialRateBp == _this.initialRateBp)&&(identical(other.initialRateFrom, _this.initialRateFrom) || other.initialRateFrom == _this.initialRateFrom));
}


@override
int get hashCode {
  final _this = this as SavingsProfileDraft;
  return Object.hash(runtimeType,_this.id,_this.accountId,_this.institution,_this.kind,_this.compounding,_this.dayCount,_this.withholdingBp,_this.lockedUntil,_this.startOn,_this.termMonths,_this.autoRenew,_this.payout,_this.payoutAccountId,_this.earlyPenaltyBp,_this.initialRateBp,_this.initialRateFrom);
}

@override
String toString() {
  final _this = this as SavingsProfileDraft;
  return 'SavingsProfileDraft(id: ${_this.id}, accountId: ${_this.accountId}, institution: ${_this.institution}, kind: ${_this.kind}, compounding: ${_this.compounding}, dayCount: ${_this.dayCount}, withholdingBp: ${_this.withholdingBp}, lockedUntil: ${_this.lockedUntil}, startOn: ${_this.startOn}, termMonths: ${_this.termMonths}, autoRenew: ${_this.autoRenew}, payout: ${_this.payout}, payoutAccountId: ${_this.payoutAccountId}, earlyPenaltyBp: ${_this.earlyPenaltyBp}, initialRateBp: ${_this.initialRateBp}, initialRateFrom: ${_this.initialRateFrom})';
}


}

/// @nodoc
abstract mixin class $SavingsProfileDraftCopyWith<$Res>  {
  factory $SavingsProfileDraftCopyWith(SavingsProfileDraft value, $Res Function(SavingsProfileDraft) _then) = _$SavingsProfileDraftCopyWithImpl;
@useResult
$Res call({
 String? id, String accountId, SavingsInstitution institution, SavingsKind kind, Compounding compounding, int dayCount, int withholdingBp, String? lockedUntil, String? startOn, int? termMonths, bool? autoRenew, CertificatePayout? payout, String? payoutAccountId, int? earlyPenaltyBp, int initialRateBp, String initialRateFrom
});




}
/// @nodoc
class _$SavingsProfileDraftCopyWithImpl<$Res>
    implements $SavingsProfileDraftCopyWith<$Res> {
  _$SavingsProfileDraftCopyWithImpl(this._self, this._then);

  final SavingsProfileDraft _self;
  final $Res Function(SavingsProfileDraft) _then;

/// Create a copy of SavingsProfileDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? accountId = null,Object? institution = null,Object? kind = null,Object? compounding = null,Object? dayCount = null,Object? withholdingBp = null,Object? lockedUntil = freezed,Object? startOn = freezed,Object? termMonths = freezed,Object? autoRenew = freezed,Object? payout = freezed,Object? payoutAccountId = freezed,Object? earlyPenaltyBp = freezed,Object? initialRateBp = null,Object? initialRateFrom = null,}) {
  return _then(SavingsProfileDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,institution: null == institution ? _self.institution : institution // ignore: cast_nullable_to_non_nullable
as SavingsInstitution,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SavingsKind,compounding: null == compounding ? _self.compounding : compounding // ignore: cast_nullable_to_non_nullable
as Compounding,dayCount: null == dayCount ? _self.dayCount : dayCount // ignore: cast_nullable_to_non_nullable
as int,withholdingBp: null == withholdingBp ? _self.withholdingBp : withholdingBp // ignore: cast_nullable_to_non_nullable
as int,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as String?,startOn: freezed == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String?,termMonths: freezed == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as CertificatePayout?,payoutAccountId: freezed == payoutAccountId ? _self.payoutAccountId : payoutAccountId // ignore: cast_nullable_to_non_nullable
as String?,earlyPenaltyBp: freezed == earlyPenaltyBp ? _self.earlyPenaltyBp : earlyPenaltyBp // ignore: cast_nullable_to_non_nullable
as int?,initialRateBp: null == initialRateBp ? _self.initialRateBp : initialRateBp // ignore: cast_nullable_to_non_nullable
as int,initialRateFrom: null == initialRateFrom ? _self.initialRateFrom : initialRateFrom // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SavingsProfileDraft].
extension SavingsProfileDraftPatterns on SavingsProfileDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavingsProfileDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavingsProfileDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavingsProfileDraft value)  $default,){
final _that = this;
switch (_that) {
case _SavingsProfileDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavingsProfileDraft value)?  $default,){
final _that = this;
switch (_that) {
case _SavingsProfileDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp,  int initialRateBp,  String initialRateFrom)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavingsProfileDraft() when $default != null:
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp,_that.initialRateBp,_that.initialRateFrom);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp,  int initialRateBp,  String initialRateFrom)  $default,) {final _that = this;
switch (_that) {
case _SavingsProfileDraft():
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp,_that.initialRateBp,_that.initialRateFrom);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String accountId,  SavingsInstitution institution,  SavingsKind kind,  Compounding compounding,  int dayCount,  int withholdingBp,  String? lockedUntil,  String? startOn,  int? termMonths,  bool? autoRenew,  CertificatePayout? payout,  String? payoutAccountId,  int? earlyPenaltyBp,  int initialRateBp,  String initialRateFrom)?  $default,) {final _that = this;
switch (_that) {
case _SavingsProfileDraft() when $default != null:
return $default(_that.id,_that.accountId,_that.institution,_that.kind,_that.compounding,_that.dayCount,_that.withholdingBp,_that.lockedUntil,_that.startOn,_that.termMonths,_that.autoRenew,_that.payout,_that.payoutAccountId,_that.earlyPenaltyBp,_that.initialRateBp,_that.initialRateFrom);case _:
  return null;

}
}

}

/// @nodoc


class _SavingsProfileDraft implements SavingsProfileDraft {
  const _SavingsProfileDraft({this.id, required this.accountId, required this.institution, required this.kind, required this.compounding, this.dayCount = 360, this.withholdingBp = 1000, this.lockedUntil, this.startOn, this.termMonths, this.autoRenew, this.payout, this.payoutAccountId, this.earlyPenaltyBp, required this.initialRateBp, required this.initialRateFrom});
  

@override final  String? id;
@override final  String accountId;
@override final  SavingsInstitution institution;
@override final  SavingsKind kind;
@override final  Compounding compounding;
@override@JsonKey() final  int dayCount;
@override@JsonKey() final  int withholdingBp;
@override final  String? lockedUntil;
@override final  String? startOn;
@override final  int? termMonths;
@override final  bool? autoRenew;
@override final  CertificatePayout? payout;
@override final  String? payoutAccountId;
@override final  int? earlyPenaltyBp;
@override final  int initialRateBp;
@override final  String initialRateFrom;

/// Create a copy of SavingsProfileDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavingsProfileDraftCopyWith<_SavingsProfileDraft> get copyWith => __$SavingsProfileDraftCopyWithImpl<_SavingsProfileDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavingsProfileDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.institution, institution) || other.institution == institution)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.compounding, compounding) || other.compounding == compounding)&&(identical(other.dayCount, dayCount) || other.dayCount == dayCount)&&(identical(other.withholdingBp, withholdingBp) || other.withholdingBp == withholdingBp)&&(identical(other.lockedUntil, lockedUntil) || other.lockedUntil == lockedUntil)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.termMonths, termMonths) || other.termMonths == termMonths)&&(identical(other.autoRenew, autoRenew) || other.autoRenew == autoRenew)&&(identical(other.payout, payout) || other.payout == payout)&&(identical(other.payoutAccountId, payoutAccountId) || other.payoutAccountId == payoutAccountId)&&(identical(other.earlyPenaltyBp, earlyPenaltyBp) || other.earlyPenaltyBp == earlyPenaltyBp)&&(identical(other.initialRateBp, initialRateBp) || other.initialRateBp == initialRateBp)&&(identical(other.initialRateFrom, initialRateFrom) || other.initialRateFrom == initialRateFrom));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,accountId,institution,kind,compounding,dayCount,withholdingBp,lockedUntil,startOn,termMonths,autoRenew,payout,payoutAccountId,earlyPenaltyBp,initialRateBp,initialRateFrom);
}

@override
String toString() {
    return 'SavingsProfileDraft(id: $id, accountId: $accountId, institution: $institution, kind: $kind, compounding: $compounding, dayCount: $dayCount, withholdingBp: $withholdingBp, lockedUntil: $lockedUntil, startOn: $startOn, termMonths: $termMonths, autoRenew: $autoRenew, payout: $payout, payoutAccountId: $payoutAccountId, earlyPenaltyBp: $earlyPenaltyBp, initialRateBp: $initialRateBp, initialRateFrom: $initialRateFrom)';
}


}

/// @nodoc
abstract mixin class _$SavingsProfileDraftCopyWith<$Res> implements $SavingsProfileDraftCopyWith<$Res> {
  factory _$SavingsProfileDraftCopyWith(_SavingsProfileDraft value, $Res Function(_SavingsProfileDraft) _then) = __$SavingsProfileDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, String accountId, SavingsInstitution institution, SavingsKind kind, Compounding compounding, int dayCount, int withholdingBp, String? lockedUntil, String? startOn, int? termMonths, bool? autoRenew, CertificatePayout? payout, String? payoutAccountId, int? earlyPenaltyBp, int initialRateBp, String initialRateFrom
});




}
/// @nodoc
class __$SavingsProfileDraftCopyWithImpl<$Res>
    implements _$SavingsProfileDraftCopyWith<$Res> {
  __$SavingsProfileDraftCopyWithImpl(this._self, this._then);

  final _SavingsProfileDraft _self;
  final $Res Function(_SavingsProfileDraft) _then;

/// Create a copy of SavingsProfileDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? accountId = null,Object? institution = null,Object? kind = null,Object? compounding = null,Object? dayCount = null,Object? withholdingBp = null,Object? lockedUntil = freezed,Object? startOn = freezed,Object? termMonths = freezed,Object? autoRenew = freezed,Object? payout = freezed,Object? payoutAccountId = freezed,Object? earlyPenaltyBp = freezed,Object? initialRateBp = null,Object? initialRateFrom = null,}) {
  return _then(_SavingsProfileDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,institution: null == institution ? _self.institution : institution // ignore: cast_nullable_to_non_nullable
as SavingsInstitution,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SavingsKind,compounding: null == compounding ? _self.compounding : compounding // ignore: cast_nullable_to_non_nullable
as Compounding,dayCount: null == dayCount ? _self.dayCount : dayCount // ignore: cast_nullable_to_non_nullable
as int,withholdingBp: null == withholdingBp ? _self.withholdingBp : withholdingBp // ignore: cast_nullable_to_non_nullable
as int,lockedUntil: freezed == lockedUntil ? _self.lockedUntil : lockedUntil // ignore: cast_nullable_to_non_nullable
as String?,startOn: freezed == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String?,termMonths: freezed == termMonths ? _self.termMonths : termMonths // ignore: cast_nullable_to_non_nullable
as int?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as CertificatePayout?,payoutAccountId: freezed == payoutAccountId ? _self.payoutAccountId : payoutAccountId // ignore: cast_nullable_to_non_nullable
as String?,earlyPenaltyBp: freezed == earlyPenaltyBp ? _self.earlyPenaltyBp : earlyPenaltyBp // ignore: cast_nullable_to_non_nullable
as int?,initialRateBp: null == initialRateBp ? _self.initialRateBp : initialRateBp // ignore: cast_nullable_to_non_nullable
as int,initialRateFrom: null == initialRateFrom ? _self.initialRateFrom : initialRateFrom // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
