// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'online_purchase.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$OnlinePurchase {

 String get id; String get name; PurchaseStatus get status;/// Local date `YYYY-MM-DD`.
 String get orderedOn; String? get courierId; String get baseCurrency; int get priceUsdMinor; int get shippingUsdMinor; int get weightTenthsLb; int get dutyBp; int get itbisBp; int get thresholdUsdMinor;/// USD → base rate used by the estimate, scaled 1e8.
 int get fxRateE8; int get estProductMinor; int get estCourierMinor; int get estTaxesMinor; int get estTotalMinor;/// Card installment plan that paid the product, if any.
 String? get productLoanId;/// Principal of [productLoanId] in the base currency (null without a
/// live plan).
 int? get productLoanBaseMinor; String? get note; List<PurchasePart> get parts;
/// Create a copy of OnlinePurchase
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OnlinePurchaseCopyWith<OnlinePurchase> get copyWith => _$OnlinePurchaseCopyWithImpl<OnlinePurchase>(this as OnlinePurchase, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OnlinePurchase;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OnlinePurchase&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.orderedOn, _this.orderedOn) || other.orderedOn == _this.orderedOn)&&(identical(other.courierId, _this.courierId) || other.courierId == _this.courierId)&&(identical(other.baseCurrency, _this.baseCurrency) || other.baseCurrency == _this.baseCurrency)&&(identical(other.priceUsdMinor, _this.priceUsdMinor) || other.priceUsdMinor == _this.priceUsdMinor)&&(identical(other.shippingUsdMinor, _this.shippingUsdMinor) || other.shippingUsdMinor == _this.shippingUsdMinor)&&(identical(other.weightTenthsLb, _this.weightTenthsLb) || other.weightTenthsLb == _this.weightTenthsLb)&&(identical(other.dutyBp, _this.dutyBp) || other.dutyBp == _this.dutyBp)&&(identical(other.itbisBp, _this.itbisBp) || other.itbisBp == _this.itbisBp)&&(identical(other.thresholdUsdMinor, _this.thresholdUsdMinor) || other.thresholdUsdMinor == _this.thresholdUsdMinor)&&(identical(other.fxRateE8, _this.fxRateE8) || other.fxRateE8 == _this.fxRateE8)&&(identical(other.estProductMinor, _this.estProductMinor) || other.estProductMinor == _this.estProductMinor)&&(identical(other.estCourierMinor, _this.estCourierMinor) || other.estCourierMinor == _this.estCourierMinor)&&(identical(other.estTaxesMinor, _this.estTaxesMinor) || other.estTaxesMinor == _this.estTaxesMinor)&&(identical(other.estTotalMinor, _this.estTotalMinor) || other.estTotalMinor == _this.estTotalMinor)&&(identical(other.productLoanId, _this.productLoanId) || other.productLoanId == _this.productLoanId)&&(identical(other.productLoanBaseMinor, _this.productLoanBaseMinor) || other.productLoanBaseMinor == _this.productLoanBaseMinor)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.parts, _this.parts));
}


@override
int get hashCode {
  final _this = this as OnlinePurchase;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.status,_this.orderedOn,_this.courierId,_this.baseCurrency,_this.priceUsdMinor,_this.shippingUsdMinor,_this.weightTenthsLb,_this.dutyBp,_this.itbisBp,_this.thresholdUsdMinor,_this.fxRateE8,_this.estProductMinor,_this.estCourierMinor,_this.estTaxesMinor,_this.estTotalMinor,_this.productLoanId,_this.productLoanBaseMinor,_this.note,const DeepCollectionEquality().hash(_this.parts)]);
}

@override
String toString() {
  final _this = this as OnlinePurchase;
  return 'OnlinePurchase(id: ${_this.id}, name: ${_this.name}, status: ${_this.status}, orderedOn: ${_this.orderedOn}, courierId: ${_this.courierId}, baseCurrency: ${_this.baseCurrency}, priceUsdMinor: ${_this.priceUsdMinor}, shippingUsdMinor: ${_this.shippingUsdMinor}, weightTenthsLb: ${_this.weightTenthsLb}, dutyBp: ${_this.dutyBp}, itbisBp: ${_this.itbisBp}, thresholdUsdMinor: ${_this.thresholdUsdMinor}, fxRateE8: ${_this.fxRateE8}, estProductMinor: ${_this.estProductMinor}, estCourierMinor: ${_this.estCourierMinor}, estTaxesMinor: ${_this.estTaxesMinor}, estTotalMinor: ${_this.estTotalMinor}, productLoanId: ${_this.productLoanId}, productLoanBaseMinor: ${_this.productLoanBaseMinor}, note: ${_this.note}, parts: ${_this.parts})';
}


}

/// @nodoc
abstract mixin class $OnlinePurchaseCopyWith<$Res>  {
  factory $OnlinePurchaseCopyWith(OnlinePurchase value, $Res Function(OnlinePurchase) _then) = _$OnlinePurchaseCopyWithImpl;
@useResult
$Res call({
 String id, String name, PurchaseStatus status, String orderedOn, String? courierId, String baseCurrency, int priceUsdMinor, int shippingUsdMinor, int weightTenthsLb, int dutyBp, int itbisBp, int thresholdUsdMinor, int fxRateE8, int estProductMinor, int estCourierMinor, int estTaxesMinor, int estTotalMinor, String? productLoanId, int? productLoanBaseMinor, String? note, List<PurchasePart> parts
});




}
/// @nodoc
class _$OnlinePurchaseCopyWithImpl<$Res>
    implements $OnlinePurchaseCopyWith<$Res> {
  _$OnlinePurchaseCopyWithImpl(this._self, this._then);

  final OnlinePurchase _self;
  final $Res Function(OnlinePurchase) _then;

/// Create a copy of OnlinePurchase
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? status = null,Object? orderedOn = null,Object? courierId = freezed,Object? baseCurrency = null,Object? priceUsdMinor = null,Object? shippingUsdMinor = null,Object? weightTenthsLb = null,Object? dutyBp = null,Object? itbisBp = null,Object? thresholdUsdMinor = null,Object? fxRateE8 = null,Object? estProductMinor = null,Object? estCourierMinor = null,Object? estTaxesMinor = null,Object? estTotalMinor = null,Object? productLoanId = freezed,Object? productLoanBaseMinor = freezed,Object? note = freezed,Object? parts = null,}) {
  return _then(OnlinePurchase(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PurchaseStatus,orderedOn: null == orderedOn ? _self.orderedOn : orderedOn // ignore: cast_nullable_to_non_nullable
as String,courierId: freezed == courierId ? _self.courierId : courierId // ignore: cast_nullable_to_non_nullable
as String?,baseCurrency: null == baseCurrency ? _self.baseCurrency : baseCurrency // ignore: cast_nullable_to_non_nullable
as String,priceUsdMinor: null == priceUsdMinor ? _self.priceUsdMinor : priceUsdMinor // ignore: cast_nullable_to_non_nullable
as int,shippingUsdMinor: null == shippingUsdMinor ? _self.shippingUsdMinor : shippingUsdMinor // ignore: cast_nullable_to_non_nullable
as int,weightTenthsLb: null == weightTenthsLb ? _self.weightTenthsLb : weightTenthsLb // ignore: cast_nullable_to_non_nullable
as int,dutyBp: null == dutyBp ? _self.dutyBp : dutyBp // ignore: cast_nullable_to_non_nullable
as int,itbisBp: null == itbisBp ? _self.itbisBp : itbisBp // ignore: cast_nullable_to_non_nullable
as int,thresholdUsdMinor: null == thresholdUsdMinor ? _self.thresholdUsdMinor : thresholdUsdMinor // ignore: cast_nullable_to_non_nullable
as int,fxRateE8: null == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int,estProductMinor: null == estProductMinor ? _self.estProductMinor : estProductMinor // ignore: cast_nullable_to_non_nullable
as int,estCourierMinor: null == estCourierMinor ? _self.estCourierMinor : estCourierMinor // ignore: cast_nullable_to_non_nullable
as int,estTaxesMinor: null == estTaxesMinor ? _self.estTaxesMinor : estTaxesMinor // ignore: cast_nullable_to_non_nullable
as int,estTotalMinor: null == estTotalMinor ? _self.estTotalMinor : estTotalMinor // ignore: cast_nullable_to_non_nullable
as int,productLoanId: freezed == productLoanId ? _self.productLoanId : productLoanId // ignore: cast_nullable_to_non_nullable
as String?,productLoanBaseMinor: freezed == productLoanBaseMinor ? _self.productLoanBaseMinor : productLoanBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,parts: null == parts ? _self.parts : parts // ignore: cast_nullable_to_non_nullable
as List<PurchasePart>,
  ));
}

}


/// Adds pattern-matching-related methods to [OnlinePurchase].
extension OnlinePurchasePatterns on OnlinePurchase {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OnlinePurchase value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OnlinePurchase() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OnlinePurchase value)  $default,){
final _that = this;
switch (_that) {
case _OnlinePurchase():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OnlinePurchase value)?  $default,){
final _that = this;
switch (_that) {
case _OnlinePurchase() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  PurchaseStatus status,  String orderedOn,  String? courierId,  String baseCurrency,  int priceUsdMinor,  int shippingUsdMinor,  int weightTenthsLb,  int dutyBp,  int itbisBp,  int thresholdUsdMinor,  int fxRateE8,  int estProductMinor,  int estCourierMinor,  int estTaxesMinor,  int estTotalMinor,  String? productLoanId,  int? productLoanBaseMinor,  String? note,  List<PurchasePart> parts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OnlinePurchase() when $default != null:
return $default(_that.id,_that.name,_that.status,_that.orderedOn,_that.courierId,_that.baseCurrency,_that.priceUsdMinor,_that.shippingUsdMinor,_that.weightTenthsLb,_that.dutyBp,_that.itbisBp,_that.thresholdUsdMinor,_that.fxRateE8,_that.estProductMinor,_that.estCourierMinor,_that.estTaxesMinor,_that.estTotalMinor,_that.productLoanId,_that.productLoanBaseMinor,_that.note,_that.parts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  PurchaseStatus status,  String orderedOn,  String? courierId,  String baseCurrency,  int priceUsdMinor,  int shippingUsdMinor,  int weightTenthsLb,  int dutyBp,  int itbisBp,  int thresholdUsdMinor,  int fxRateE8,  int estProductMinor,  int estCourierMinor,  int estTaxesMinor,  int estTotalMinor,  String? productLoanId,  int? productLoanBaseMinor,  String? note,  List<PurchasePart> parts)  $default,) {final _that = this;
switch (_that) {
case _OnlinePurchase():
return $default(_that.id,_that.name,_that.status,_that.orderedOn,_that.courierId,_that.baseCurrency,_that.priceUsdMinor,_that.shippingUsdMinor,_that.weightTenthsLb,_that.dutyBp,_that.itbisBp,_that.thresholdUsdMinor,_that.fxRateE8,_that.estProductMinor,_that.estCourierMinor,_that.estTaxesMinor,_that.estTotalMinor,_that.productLoanId,_that.productLoanBaseMinor,_that.note,_that.parts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  PurchaseStatus status,  String orderedOn,  String? courierId,  String baseCurrency,  int priceUsdMinor,  int shippingUsdMinor,  int weightTenthsLb,  int dutyBp,  int itbisBp,  int thresholdUsdMinor,  int fxRateE8,  int estProductMinor,  int estCourierMinor,  int estTaxesMinor,  int estTotalMinor,  String? productLoanId,  int? productLoanBaseMinor,  String? note,  List<PurchasePart> parts)?  $default,) {final _that = this;
switch (_that) {
case _OnlinePurchase() when $default != null:
return $default(_that.id,_that.name,_that.status,_that.orderedOn,_that.courierId,_that.baseCurrency,_that.priceUsdMinor,_that.shippingUsdMinor,_that.weightTenthsLb,_that.dutyBp,_that.itbisBp,_that.thresholdUsdMinor,_that.fxRateE8,_that.estProductMinor,_that.estCourierMinor,_that.estTaxesMinor,_that.estTotalMinor,_that.productLoanId,_that.productLoanBaseMinor,_that.note,_that.parts);case _:
  return null;

}
}

}

/// @nodoc


class _OnlinePurchase extends OnlinePurchase {
  const _OnlinePurchase({required this.id, required this.name, required this.status, required this.orderedOn, this.courierId, required this.baseCurrency, required this.priceUsdMinor, required this.shippingUsdMinor, required this.weightTenthsLb, required this.dutyBp, required this.itbisBp, required this.thresholdUsdMinor, required this.fxRateE8, required this.estProductMinor, required this.estCourierMinor, required this.estTaxesMinor, required this.estTotalMinor, this.productLoanId, this.productLoanBaseMinor, this.note,  List<PurchasePart> parts = const <PurchasePart>[]}): _parts = parts,super._();
  

@override final  String id;
@override final  String name;
@override final  PurchaseStatus status;
/// Local date `YYYY-MM-DD`.
@override final  String orderedOn;
@override final  String? courierId;
@override final  String baseCurrency;
@override final  int priceUsdMinor;
@override final  int shippingUsdMinor;
@override final  int weightTenthsLb;
@override final  int dutyBp;
@override final  int itbisBp;
@override final  int thresholdUsdMinor;
/// USD → base rate used by the estimate, scaled 1e8.
@override final  int fxRateE8;
@override final  int estProductMinor;
@override final  int estCourierMinor;
@override final  int estTaxesMinor;
@override final  int estTotalMinor;
/// Card installment plan that paid the product, if any.
@override final  String? productLoanId;
/// Principal of [productLoanId] in the base currency (null without a
/// live plan).
@override final  int? productLoanBaseMinor;
@override final  String? note;
 final  List<PurchasePart> _parts;
@override@JsonKey() List<PurchasePart> get parts {
  if (_parts is EqualUnmodifiableListView) return _parts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_parts);
}


/// Create a copy of OnlinePurchase
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OnlinePurchaseCopyWith<_OnlinePurchase> get copyWith => __$OnlinePurchaseCopyWithImpl<_OnlinePurchase>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OnlinePurchase&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.status, status) || other.status == status)&&(identical(other.orderedOn, orderedOn) || other.orderedOn == orderedOn)&&(identical(other.courierId, courierId) || other.courierId == courierId)&&(identical(other.baseCurrency, baseCurrency) || other.baseCurrency == baseCurrency)&&(identical(other.priceUsdMinor, priceUsdMinor) || other.priceUsdMinor == priceUsdMinor)&&(identical(other.shippingUsdMinor, shippingUsdMinor) || other.shippingUsdMinor == shippingUsdMinor)&&(identical(other.weightTenthsLb, weightTenthsLb) || other.weightTenthsLb == weightTenthsLb)&&(identical(other.dutyBp, dutyBp) || other.dutyBp == dutyBp)&&(identical(other.itbisBp, itbisBp) || other.itbisBp == itbisBp)&&(identical(other.thresholdUsdMinor, thresholdUsdMinor) || other.thresholdUsdMinor == thresholdUsdMinor)&&(identical(other.fxRateE8, fxRateE8) || other.fxRateE8 == fxRateE8)&&(identical(other.estProductMinor, estProductMinor) || other.estProductMinor == estProductMinor)&&(identical(other.estCourierMinor, estCourierMinor) || other.estCourierMinor == estCourierMinor)&&(identical(other.estTaxesMinor, estTaxesMinor) || other.estTaxesMinor == estTaxesMinor)&&(identical(other.estTotalMinor, estTotalMinor) || other.estTotalMinor == estTotalMinor)&&(identical(other.productLoanId, productLoanId) || other.productLoanId == productLoanId)&&(identical(other.productLoanBaseMinor, productLoanBaseMinor) || other.productLoanBaseMinor == productLoanBaseMinor)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.parts, _parts));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,name,status,orderedOn,courierId,baseCurrency,priceUsdMinor,shippingUsdMinor,weightTenthsLb,dutyBp,itbisBp,thresholdUsdMinor,fxRateE8,estProductMinor,estCourierMinor,estTaxesMinor,estTotalMinor,productLoanId,productLoanBaseMinor,note,const DeepCollectionEquality().hash(_parts)]);
}

@override
String toString() {
    return 'OnlinePurchase(id: $id, name: $name, status: $status, orderedOn: $orderedOn, courierId: $courierId, baseCurrency: $baseCurrency, priceUsdMinor: $priceUsdMinor, shippingUsdMinor: $shippingUsdMinor, weightTenthsLb: $weightTenthsLb, dutyBp: $dutyBp, itbisBp: $itbisBp, thresholdUsdMinor: $thresholdUsdMinor, fxRateE8: $fxRateE8, estProductMinor: $estProductMinor, estCourierMinor: $estCourierMinor, estTaxesMinor: $estTaxesMinor, estTotalMinor: $estTotalMinor, productLoanId: $productLoanId, productLoanBaseMinor: $productLoanBaseMinor, note: $note, parts: $parts)';
}


}

/// @nodoc
abstract mixin class _$OnlinePurchaseCopyWith<$Res> implements $OnlinePurchaseCopyWith<$Res> {
  factory _$OnlinePurchaseCopyWith(_OnlinePurchase value, $Res Function(_OnlinePurchase) _then) = __$OnlinePurchaseCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, PurchaseStatus status, String orderedOn, String? courierId, String baseCurrency, int priceUsdMinor, int shippingUsdMinor, int weightTenthsLb, int dutyBp, int itbisBp, int thresholdUsdMinor, int fxRateE8, int estProductMinor, int estCourierMinor, int estTaxesMinor, int estTotalMinor, String? productLoanId, int? productLoanBaseMinor, String? note, List<PurchasePart> parts
});




}
/// @nodoc
class __$OnlinePurchaseCopyWithImpl<$Res>
    implements _$OnlinePurchaseCopyWith<$Res> {
  __$OnlinePurchaseCopyWithImpl(this._self, this._then);

  final _OnlinePurchase _self;
  final $Res Function(_OnlinePurchase) _then;

/// Create a copy of OnlinePurchase
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? status = null,Object? orderedOn = null,Object? courierId = freezed,Object? baseCurrency = null,Object? priceUsdMinor = null,Object? shippingUsdMinor = null,Object? weightTenthsLb = null,Object? dutyBp = null,Object? itbisBp = null,Object? thresholdUsdMinor = null,Object? fxRateE8 = null,Object? estProductMinor = null,Object? estCourierMinor = null,Object? estTaxesMinor = null,Object? estTotalMinor = null,Object? productLoanId = freezed,Object? productLoanBaseMinor = freezed,Object? note = freezed,Object? parts = null,}) {
  return _then(_OnlinePurchase(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PurchaseStatus,orderedOn: null == orderedOn ? _self.orderedOn : orderedOn // ignore: cast_nullable_to_non_nullable
as String,courierId: freezed == courierId ? _self.courierId : courierId // ignore: cast_nullable_to_non_nullable
as String?,baseCurrency: null == baseCurrency ? _self.baseCurrency : baseCurrency // ignore: cast_nullable_to_non_nullable
as String,priceUsdMinor: null == priceUsdMinor ? _self.priceUsdMinor : priceUsdMinor // ignore: cast_nullable_to_non_nullable
as int,shippingUsdMinor: null == shippingUsdMinor ? _self.shippingUsdMinor : shippingUsdMinor // ignore: cast_nullable_to_non_nullable
as int,weightTenthsLb: null == weightTenthsLb ? _self.weightTenthsLb : weightTenthsLb // ignore: cast_nullable_to_non_nullable
as int,dutyBp: null == dutyBp ? _self.dutyBp : dutyBp // ignore: cast_nullable_to_non_nullable
as int,itbisBp: null == itbisBp ? _self.itbisBp : itbisBp // ignore: cast_nullable_to_non_nullable
as int,thresholdUsdMinor: null == thresholdUsdMinor ? _self.thresholdUsdMinor : thresholdUsdMinor // ignore: cast_nullable_to_non_nullable
as int,fxRateE8: null == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int,estProductMinor: null == estProductMinor ? _self.estProductMinor : estProductMinor // ignore: cast_nullable_to_non_nullable
as int,estCourierMinor: null == estCourierMinor ? _self.estCourierMinor : estCourierMinor // ignore: cast_nullable_to_non_nullable
as int,estTaxesMinor: null == estTaxesMinor ? _self.estTaxesMinor : estTaxesMinor // ignore: cast_nullable_to_non_nullable
as int,estTotalMinor: null == estTotalMinor ? _self.estTotalMinor : estTotalMinor // ignore: cast_nullable_to_non_nullable
as int,productLoanId: freezed == productLoanId ? _self.productLoanId : productLoanId // ignore: cast_nullable_to_non_nullable
as String?,productLoanBaseMinor: freezed == productLoanBaseMinor ? _self.productLoanBaseMinor : productLoanBaseMinor // ignore: cast_nullable_to_non_nullable
as int?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,parts: null == parts ? _self._parts : parts // ignore: cast_nullable_to_non_nullable
as List<PurchasePart>,
  ));
}


}

// dart format on
