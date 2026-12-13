// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'loan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Loan {

 String get id; String get name; LoanDirection get direction; String? get counterpartyId; String? get counterpartyName; String get accountId; String? get paymentAccountId; int get principalMinor; String get currencyCode; int get interestRateBp; InterestMethod get interestMethod; String get startOn; int? get termCount; LoanFrequency get frequency; int? get intervalDays; String? get firstDueOn; LoanStatus get status; String? get notes; int get remainingPrincipalMinor;/// A disbursement transfer is stored for this loan.
 bool get hasDisbursement;/// Disbursement amount on the payment-account side (its currency).
 int? get disbursementAccountAmountMinor; RateEntry get rateEntry; int get closingCostMinor; LateFeeKind get lateFeeKind; int get lateFeeBp; int get lateFeeMinor; int get lateGraceDays; int get prepayPenaltyBp; int? get prepayPenaltyMonths; CollateralKind get collateralKind; String? get collateralNote;/// Credit card that collects a card plan (null for other loans).
 String? get cardAccountId; CardPlanKind? get cardPlanKind;/// Where the disbursement went; null = [paymentAccountId].
 String? get disbursementAccountId;/// Category of the purchase expense of an installment purchase.
 String? get purchaseCategoryId;
/// Create a copy of Loan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanCopyWith<Loan> get copyWith => _$LoanCopyWithImpl<Loan>(this as Loan, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Loan;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Loan&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.direction, _this.direction) || other.direction == _this.direction)&&(identical(other.counterpartyId, _this.counterpartyId) || other.counterpartyId == _this.counterpartyId)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.paymentAccountId, _this.paymentAccountId) || other.paymentAccountId == _this.paymentAccountId)&&(identical(other.principalMinor, _this.principalMinor) || other.principalMinor == _this.principalMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.interestRateBp, _this.interestRateBp) || other.interestRateBp == _this.interestRateBp)&&(identical(other.interestMethod, _this.interestMethod) || other.interestMethod == _this.interestMethod)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.termCount, _this.termCount) || other.termCount == _this.termCount)&&(identical(other.frequency, _this.frequency) || other.frequency == _this.frequency)&&(identical(other.intervalDays, _this.intervalDays) || other.intervalDays == _this.intervalDays)&&(identical(other.firstDueOn, _this.firstDueOn) || other.firstDueOn == _this.firstDueOn)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.remainingPrincipalMinor, _this.remainingPrincipalMinor) || other.remainingPrincipalMinor == _this.remainingPrincipalMinor)&&(identical(other.hasDisbursement, _this.hasDisbursement) || other.hasDisbursement == _this.hasDisbursement)&&(identical(other.disbursementAccountAmountMinor, _this.disbursementAccountAmountMinor) || other.disbursementAccountAmountMinor == _this.disbursementAccountAmountMinor)&&(identical(other.rateEntry, _this.rateEntry) || other.rateEntry == _this.rateEntry)&&(identical(other.closingCostMinor, _this.closingCostMinor) || other.closingCostMinor == _this.closingCostMinor)&&(identical(other.lateFeeKind, _this.lateFeeKind) || other.lateFeeKind == _this.lateFeeKind)&&(identical(other.lateFeeBp, _this.lateFeeBp) || other.lateFeeBp == _this.lateFeeBp)&&(identical(other.lateFeeMinor, _this.lateFeeMinor) || other.lateFeeMinor == _this.lateFeeMinor)&&(identical(other.lateGraceDays, _this.lateGraceDays) || other.lateGraceDays == _this.lateGraceDays)&&(identical(other.prepayPenaltyBp, _this.prepayPenaltyBp) || other.prepayPenaltyBp == _this.prepayPenaltyBp)&&(identical(other.prepayPenaltyMonths, _this.prepayPenaltyMonths) || other.prepayPenaltyMonths == _this.prepayPenaltyMonths)&&(identical(other.collateralKind, _this.collateralKind) || other.collateralKind == _this.collateralKind)&&(identical(other.collateralNote, _this.collateralNote) || other.collateralNote == _this.collateralNote)&&(identical(other.cardAccountId, _this.cardAccountId) || other.cardAccountId == _this.cardAccountId)&&(identical(other.cardPlanKind, _this.cardPlanKind) || other.cardPlanKind == _this.cardPlanKind)&&(identical(other.disbursementAccountId, _this.disbursementAccountId) || other.disbursementAccountId == _this.disbursementAccountId)&&(identical(other.purchaseCategoryId, _this.purchaseCategoryId) || other.purchaseCategoryId == _this.purchaseCategoryId));
}


@override
int get hashCode {
  final _this = this as Loan;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.direction,_this.counterpartyId,_this.counterpartyName,_this.accountId,_this.paymentAccountId,_this.principalMinor,_this.currencyCode,_this.interestRateBp,_this.interestMethod,_this.startOn,_this.termCount,_this.frequency,_this.intervalDays,_this.firstDueOn,_this.status,_this.notes,_this.remainingPrincipalMinor,_this.hasDisbursement,_this.disbursementAccountAmountMinor,_this.rateEntry,_this.closingCostMinor,_this.lateFeeKind,_this.lateFeeBp,_this.lateFeeMinor,_this.lateGraceDays,_this.prepayPenaltyBp,_this.prepayPenaltyMonths,_this.collateralKind,_this.collateralNote,_this.cardAccountId,_this.cardPlanKind,_this.disbursementAccountId,_this.purchaseCategoryId]);
}

@override
String toString() {
  final _this = this as Loan;
  return 'Loan(id: ${_this.id}, name: ${_this.name}, direction: ${_this.direction}, counterpartyId: ${_this.counterpartyId}, counterpartyName: ${_this.counterpartyName}, accountId: ${_this.accountId}, paymentAccountId: ${_this.paymentAccountId}, principalMinor: ${_this.principalMinor}, currencyCode: ${_this.currencyCode}, interestRateBp: ${_this.interestRateBp}, interestMethod: ${_this.interestMethod}, startOn: ${_this.startOn}, termCount: ${_this.termCount}, frequency: ${_this.frequency}, intervalDays: ${_this.intervalDays}, firstDueOn: ${_this.firstDueOn}, status: ${_this.status}, notes: ${_this.notes}, remainingPrincipalMinor: ${_this.remainingPrincipalMinor}, hasDisbursement: ${_this.hasDisbursement}, disbursementAccountAmountMinor: ${_this.disbursementAccountAmountMinor}, rateEntry: ${_this.rateEntry}, closingCostMinor: ${_this.closingCostMinor}, lateFeeKind: ${_this.lateFeeKind}, lateFeeBp: ${_this.lateFeeBp}, lateFeeMinor: ${_this.lateFeeMinor}, lateGraceDays: ${_this.lateGraceDays}, prepayPenaltyBp: ${_this.prepayPenaltyBp}, prepayPenaltyMonths: ${_this.prepayPenaltyMonths}, collateralKind: ${_this.collateralKind}, collateralNote: ${_this.collateralNote}, cardAccountId: ${_this.cardAccountId}, cardPlanKind: ${_this.cardPlanKind}, disbursementAccountId: ${_this.disbursementAccountId}, purchaseCategoryId: ${_this.purchaseCategoryId})';
}


}

/// @nodoc
abstract mixin class $LoanCopyWith<$Res>  {
  factory $LoanCopyWith(Loan value, $Res Function(Loan) _then) = _$LoanCopyWithImpl;
@useResult
$Res call({
 String id, String name, LoanDirection direction, String? counterpartyId, String? counterpartyName, String accountId, String? paymentAccountId, int principalMinor, String currencyCode, int interestRateBp, InterestMethod interestMethod, String startOn, int? termCount, LoanFrequency frequency, int? intervalDays, String? firstDueOn, LoanStatus status, String? notes, int remainingPrincipalMinor, bool hasDisbursement, int? disbursementAccountAmountMinor, RateEntry rateEntry, int closingCostMinor, LateFeeKind lateFeeKind, int lateFeeBp, int lateFeeMinor, int lateGraceDays, int prepayPenaltyBp, int? prepayPenaltyMonths, CollateralKind collateralKind, String? collateralNote, String? cardAccountId, CardPlanKind? cardPlanKind, String? disbursementAccountId, String? purchaseCategoryId
});




}
/// @nodoc
class _$LoanCopyWithImpl<$Res>
    implements $LoanCopyWith<$Res> {
  _$LoanCopyWithImpl(this._self, this._then);

  final Loan _self;
  final $Res Function(Loan) _then;

/// Create a copy of Loan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? direction = null,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? accountId = null,Object? paymentAccountId = freezed,Object? principalMinor = null,Object? currencyCode = null,Object? interestRateBp = null,Object? interestMethod = null,Object? startOn = null,Object? termCount = freezed,Object? frequency = null,Object? intervalDays = freezed,Object? firstDueOn = freezed,Object? status = null,Object? notes = freezed,Object? remainingPrincipalMinor = null,Object? hasDisbursement = null,Object? disbursementAccountAmountMinor = freezed,Object? rateEntry = null,Object? closingCostMinor = null,Object? lateFeeKind = null,Object? lateFeeBp = null,Object? lateFeeMinor = null,Object? lateGraceDays = null,Object? prepayPenaltyBp = null,Object? prepayPenaltyMonths = freezed,Object? collateralKind = null,Object? collateralNote = freezed,Object? cardAccountId = freezed,Object? cardPlanKind = freezed,Object? disbursementAccountId = freezed,Object? purchaseCategoryId = freezed,}) {
  return _then(Loan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as LoanDirection,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,paymentAccountId: freezed == paymentAccountId ? _self.paymentAccountId : paymentAccountId // ignore: cast_nullable_to_non_nullable
as String?,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,interestRateBp: null == interestRateBp ? _self.interestRateBp : interestRateBp // ignore: cast_nullable_to_non_nullable
as int,interestMethod: null == interestMethod ? _self.interestMethod : interestMethod // ignore: cast_nullable_to_non_nullable
as InterestMethod,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,termCount: freezed == termCount ? _self.termCount : termCount // ignore: cast_nullable_to_non_nullable
as int?,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as LoanFrequency,intervalDays: freezed == intervalDays ? _self.intervalDays : intervalDays // ignore: cast_nullable_to_non_nullable
as int?,firstDueOn: freezed == firstDueOn ? _self.firstDueOn : firstDueOn // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as LoanStatus,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,remainingPrincipalMinor: null == remainingPrincipalMinor ? _self.remainingPrincipalMinor : remainingPrincipalMinor // ignore: cast_nullable_to_non_nullable
as int,hasDisbursement: null == hasDisbursement ? _self.hasDisbursement : hasDisbursement // ignore: cast_nullable_to_non_nullable
as bool,disbursementAccountAmountMinor: freezed == disbursementAccountAmountMinor ? _self.disbursementAccountAmountMinor : disbursementAccountAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,rateEntry: null == rateEntry ? _self.rateEntry : rateEntry // ignore: cast_nullable_to_non_nullable
as RateEntry,closingCostMinor: null == closingCostMinor ? _self.closingCostMinor : closingCostMinor // ignore: cast_nullable_to_non_nullable
as int,lateFeeKind: null == lateFeeKind ? _self.lateFeeKind : lateFeeKind // ignore: cast_nullable_to_non_nullable
as LateFeeKind,lateFeeBp: null == lateFeeBp ? _self.lateFeeBp : lateFeeBp // ignore: cast_nullable_to_non_nullable
as int,lateFeeMinor: null == lateFeeMinor ? _self.lateFeeMinor : lateFeeMinor // ignore: cast_nullable_to_non_nullable
as int,lateGraceDays: null == lateGraceDays ? _self.lateGraceDays : lateGraceDays // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyBp: null == prepayPenaltyBp ? _self.prepayPenaltyBp : prepayPenaltyBp // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyMonths: freezed == prepayPenaltyMonths ? _self.prepayPenaltyMonths : prepayPenaltyMonths // ignore: cast_nullable_to_non_nullable
as int?,collateralKind: null == collateralKind ? _self.collateralKind : collateralKind // ignore: cast_nullable_to_non_nullable
as CollateralKind,collateralNote: freezed == collateralNote ? _self.collateralNote : collateralNote // ignore: cast_nullable_to_non_nullable
as String?,cardAccountId: freezed == cardAccountId ? _self.cardAccountId : cardAccountId // ignore: cast_nullable_to_non_nullable
as String?,cardPlanKind: freezed == cardPlanKind ? _self.cardPlanKind : cardPlanKind // ignore: cast_nullable_to_non_nullable
as CardPlanKind?,disbursementAccountId: freezed == disbursementAccountId ? _self.disbursementAccountId : disbursementAccountId // ignore: cast_nullable_to_non_nullable
as String?,purchaseCategoryId: freezed == purchaseCategoryId ? _self.purchaseCategoryId : purchaseCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Loan].
extension LoanPatterns on Loan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Loan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Loan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Loan value)  $default,){
final _that = this;
switch (_that) {
case _Loan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Loan value)?  $default,){
final _that = this;
switch (_that) {
case _Loan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  LoanDirection direction,  String? counterpartyId,  String? counterpartyName,  String accountId,  String? paymentAccountId,  int principalMinor,  String currencyCode,  int interestRateBp,  InterestMethod interestMethod,  String startOn,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String? firstDueOn,  LoanStatus status,  String? notes,  int remainingPrincipalMinor,  bool hasDisbursement,  int? disbursementAccountAmountMinor,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Loan() when $default != null:
return $default(_that.id,_that.name,_that.direction,_that.counterpartyId,_that.counterpartyName,_that.accountId,_that.paymentAccountId,_that.principalMinor,_that.currencyCode,_that.interestRateBp,_that.interestMethod,_that.startOn,_that.termCount,_that.frequency,_that.intervalDays,_that.firstDueOn,_that.status,_that.notes,_that.remainingPrincipalMinor,_that.hasDisbursement,_that.disbursementAccountAmountMinor,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  LoanDirection direction,  String? counterpartyId,  String? counterpartyName,  String accountId,  String? paymentAccountId,  int principalMinor,  String currencyCode,  int interestRateBp,  InterestMethod interestMethod,  String startOn,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String? firstDueOn,  LoanStatus status,  String? notes,  int remainingPrincipalMinor,  bool hasDisbursement,  int? disbursementAccountAmountMinor,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)  $default,) {final _that = this;
switch (_that) {
case _Loan():
return $default(_that.id,_that.name,_that.direction,_that.counterpartyId,_that.counterpartyName,_that.accountId,_that.paymentAccountId,_that.principalMinor,_that.currencyCode,_that.interestRateBp,_that.interestMethod,_that.startOn,_that.termCount,_that.frequency,_that.intervalDays,_that.firstDueOn,_that.status,_that.notes,_that.remainingPrincipalMinor,_that.hasDisbursement,_that.disbursementAccountAmountMinor,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  LoanDirection direction,  String? counterpartyId,  String? counterpartyName,  String accountId,  String? paymentAccountId,  int principalMinor,  String currencyCode,  int interestRateBp,  InterestMethod interestMethod,  String startOn,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String? firstDueOn,  LoanStatus status,  String? notes,  int remainingPrincipalMinor,  bool hasDisbursement,  int? disbursementAccountAmountMinor,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)?  $default,) {final _that = this;
switch (_that) {
case _Loan() when $default != null:
return $default(_that.id,_that.name,_that.direction,_that.counterpartyId,_that.counterpartyName,_that.accountId,_that.paymentAccountId,_that.principalMinor,_that.currencyCode,_that.interestRateBp,_that.interestMethod,_that.startOn,_that.termCount,_that.frequency,_that.intervalDays,_that.firstDueOn,_that.status,_that.notes,_that.remainingPrincipalMinor,_that.hasDisbursement,_that.disbursementAccountAmountMinor,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
  return null;

}
}

}

/// @nodoc


class _Loan extends Loan {
  const _Loan({required this.id, required this.name, required this.direction, this.counterpartyId, this.counterpartyName, required this.accountId, this.paymentAccountId, required this.principalMinor, required this.currencyCode, required this.interestRateBp, required this.interestMethod, required this.startOn, this.termCount, required this.frequency, this.intervalDays, this.firstDueOn, required this.status, this.notes, required this.remainingPrincipalMinor, this.hasDisbursement = false, this.disbursementAccountAmountMinor, this.rateEntry = RateEntry.annual, this.closingCostMinor = 0, this.lateFeeKind = LateFeeKind.none, this.lateFeeBp = 0, this.lateFeeMinor = 0, this.lateGraceDays = 0, this.prepayPenaltyBp = 0, this.prepayPenaltyMonths, this.collateralKind = CollateralKind.none, this.collateralNote, this.cardAccountId, this.cardPlanKind, this.disbursementAccountId, this.purchaseCategoryId}): super._();
  

@override final  String id;
@override final  String name;
@override final  LoanDirection direction;
@override final  String? counterpartyId;
@override final  String? counterpartyName;
@override final  String accountId;
@override final  String? paymentAccountId;
@override final  int principalMinor;
@override final  String currencyCode;
@override final  int interestRateBp;
@override final  InterestMethod interestMethod;
@override final  String startOn;
@override final  int? termCount;
@override final  LoanFrequency frequency;
@override final  int? intervalDays;
@override final  String? firstDueOn;
@override final  LoanStatus status;
@override final  String? notes;
@override final  int remainingPrincipalMinor;
/// A disbursement transfer is stored for this loan.
@override@JsonKey() final  bool hasDisbursement;
/// Disbursement amount on the payment-account side (its currency).
@override final  int? disbursementAccountAmountMinor;
@override@JsonKey() final  RateEntry rateEntry;
@override@JsonKey() final  int closingCostMinor;
@override@JsonKey() final  LateFeeKind lateFeeKind;
@override@JsonKey() final  int lateFeeBp;
@override@JsonKey() final  int lateFeeMinor;
@override@JsonKey() final  int lateGraceDays;
@override@JsonKey() final  int prepayPenaltyBp;
@override final  int? prepayPenaltyMonths;
@override@JsonKey() final  CollateralKind collateralKind;
@override final  String? collateralNote;
/// Credit card that collects a card plan (null for other loans).
@override final  String? cardAccountId;
@override final  CardPlanKind? cardPlanKind;
/// Where the disbursement went; null = [paymentAccountId].
@override final  String? disbursementAccountId;
/// Category of the purchase expense of an installment purchase.
@override final  String? purchaseCategoryId;

/// Create a copy of Loan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanCopyWith<_Loan> get copyWith => __$LoanCopyWithImpl<_Loan>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Loan&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.counterpartyId, counterpartyId) || other.counterpartyId == counterpartyId)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.paymentAccountId, paymentAccountId) || other.paymentAccountId == paymentAccountId)&&(identical(other.principalMinor, principalMinor) || other.principalMinor == principalMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.interestRateBp, interestRateBp) || other.interestRateBp == interestRateBp)&&(identical(other.interestMethod, interestMethod) || other.interestMethod == interestMethod)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.termCount, termCount) || other.termCount == termCount)&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.intervalDays, intervalDays) || other.intervalDays == intervalDays)&&(identical(other.firstDueOn, firstDueOn) || other.firstDueOn == firstDueOn)&&(identical(other.status, status) || other.status == status)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.remainingPrincipalMinor, remainingPrincipalMinor) || other.remainingPrincipalMinor == remainingPrincipalMinor)&&(identical(other.hasDisbursement, hasDisbursement) || other.hasDisbursement == hasDisbursement)&&(identical(other.disbursementAccountAmountMinor, disbursementAccountAmountMinor) || other.disbursementAccountAmountMinor == disbursementAccountAmountMinor)&&(identical(other.rateEntry, rateEntry) || other.rateEntry == rateEntry)&&(identical(other.closingCostMinor, closingCostMinor) || other.closingCostMinor == closingCostMinor)&&(identical(other.lateFeeKind, lateFeeKind) || other.lateFeeKind == lateFeeKind)&&(identical(other.lateFeeBp, lateFeeBp) || other.lateFeeBp == lateFeeBp)&&(identical(other.lateFeeMinor, lateFeeMinor) || other.lateFeeMinor == lateFeeMinor)&&(identical(other.lateGraceDays, lateGraceDays) || other.lateGraceDays == lateGraceDays)&&(identical(other.prepayPenaltyBp, prepayPenaltyBp) || other.prepayPenaltyBp == prepayPenaltyBp)&&(identical(other.prepayPenaltyMonths, prepayPenaltyMonths) || other.prepayPenaltyMonths == prepayPenaltyMonths)&&(identical(other.collateralKind, collateralKind) || other.collateralKind == collateralKind)&&(identical(other.collateralNote, collateralNote) || other.collateralNote == collateralNote)&&(identical(other.cardAccountId, cardAccountId) || other.cardAccountId == cardAccountId)&&(identical(other.cardPlanKind, cardPlanKind) || other.cardPlanKind == cardPlanKind)&&(identical(other.disbursementAccountId, disbursementAccountId) || other.disbursementAccountId == disbursementAccountId)&&(identical(other.purchaseCategoryId, purchaseCategoryId) || other.purchaseCategoryId == purchaseCategoryId));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,name,direction,counterpartyId,counterpartyName,accountId,paymentAccountId,principalMinor,currencyCode,interestRateBp,interestMethod,startOn,termCount,frequency,intervalDays,firstDueOn,status,notes,remainingPrincipalMinor,hasDisbursement,disbursementAccountAmountMinor,rateEntry,closingCostMinor,lateFeeKind,lateFeeBp,lateFeeMinor,lateGraceDays,prepayPenaltyBp,prepayPenaltyMonths,collateralKind,collateralNote,cardAccountId,cardPlanKind,disbursementAccountId,purchaseCategoryId]);
}

@override
String toString() {
    return 'Loan(id: $id, name: $name, direction: $direction, counterpartyId: $counterpartyId, counterpartyName: $counterpartyName, accountId: $accountId, paymentAccountId: $paymentAccountId, principalMinor: $principalMinor, currencyCode: $currencyCode, interestRateBp: $interestRateBp, interestMethod: $interestMethod, startOn: $startOn, termCount: $termCount, frequency: $frequency, intervalDays: $intervalDays, firstDueOn: $firstDueOn, status: $status, notes: $notes, remainingPrincipalMinor: $remainingPrincipalMinor, hasDisbursement: $hasDisbursement, disbursementAccountAmountMinor: $disbursementAccountAmountMinor, rateEntry: $rateEntry, closingCostMinor: $closingCostMinor, lateFeeKind: $lateFeeKind, lateFeeBp: $lateFeeBp, lateFeeMinor: $lateFeeMinor, lateGraceDays: $lateGraceDays, prepayPenaltyBp: $prepayPenaltyBp, prepayPenaltyMonths: $prepayPenaltyMonths, collateralKind: $collateralKind, collateralNote: $collateralNote, cardAccountId: $cardAccountId, cardPlanKind: $cardPlanKind, disbursementAccountId: $disbursementAccountId, purchaseCategoryId: $purchaseCategoryId)';
}


}

/// @nodoc
abstract mixin class _$LoanCopyWith<$Res> implements $LoanCopyWith<$Res> {
  factory _$LoanCopyWith(_Loan value, $Res Function(_Loan) _then) = __$LoanCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, LoanDirection direction, String? counterpartyId, String? counterpartyName, String accountId, String? paymentAccountId, int principalMinor, String currencyCode, int interestRateBp, InterestMethod interestMethod, String startOn, int? termCount, LoanFrequency frequency, int? intervalDays, String? firstDueOn, LoanStatus status, String? notes, int remainingPrincipalMinor, bool hasDisbursement, int? disbursementAccountAmountMinor, RateEntry rateEntry, int closingCostMinor, LateFeeKind lateFeeKind, int lateFeeBp, int lateFeeMinor, int lateGraceDays, int prepayPenaltyBp, int? prepayPenaltyMonths, CollateralKind collateralKind, String? collateralNote, String? cardAccountId, CardPlanKind? cardPlanKind, String? disbursementAccountId, String? purchaseCategoryId
});




}
/// @nodoc
class __$LoanCopyWithImpl<$Res>
    implements _$LoanCopyWith<$Res> {
  __$LoanCopyWithImpl(this._self, this._then);

  final _Loan _self;
  final $Res Function(_Loan) _then;

/// Create a copy of Loan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? direction = null,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? accountId = null,Object? paymentAccountId = freezed,Object? principalMinor = null,Object? currencyCode = null,Object? interestRateBp = null,Object? interestMethod = null,Object? startOn = null,Object? termCount = freezed,Object? frequency = null,Object? intervalDays = freezed,Object? firstDueOn = freezed,Object? status = null,Object? notes = freezed,Object? remainingPrincipalMinor = null,Object? hasDisbursement = null,Object? disbursementAccountAmountMinor = freezed,Object? rateEntry = null,Object? closingCostMinor = null,Object? lateFeeKind = null,Object? lateFeeBp = null,Object? lateFeeMinor = null,Object? lateGraceDays = null,Object? prepayPenaltyBp = null,Object? prepayPenaltyMonths = freezed,Object? collateralKind = null,Object? collateralNote = freezed,Object? cardAccountId = freezed,Object? cardPlanKind = freezed,Object? disbursementAccountId = freezed,Object? purchaseCategoryId = freezed,}) {
  return _then(_Loan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as LoanDirection,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,paymentAccountId: freezed == paymentAccountId ? _self.paymentAccountId : paymentAccountId // ignore: cast_nullable_to_non_nullable
as String?,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,interestRateBp: null == interestRateBp ? _self.interestRateBp : interestRateBp // ignore: cast_nullable_to_non_nullable
as int,interestMethod: null == interestMethod ? _self.interestMethod : interestMethod // ignore: cast_nullable_to_non_nullable
as InterestMethod,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,termCount: freezed == termCount ? _self.termCount : termCount // ignore: cast_nullable_to_non_nullable
as int?,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as LoanFrequency,intervalDays: freezed == intervalDays ? _self.intervalDays : intervalDays // ignore: cast_nullable_to_non_nullable
as int?,firstDueOn: freezed == firstDueOn ? _self.firstDueOn : firstDueOn // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as LoanStatus,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,remainingPrincipalMinor: null == remainingPrincipalMinor ? _self.remainingPrincipalMinor : remainingPrincipalMinor // ignore: cast_nullable_to_non_nullable
as int,hasDisbursement: null == hasDisbursement ? _self.hasDisbursement : hasDisbursement // ignore: cast_nullable_to_non_nullable
as bool,disbursementAccountAmountMinor: freezed == disbursementAccountAmountMinor ? _self.disbursementAccountAmountMinor : disbursementAccountAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,rateEntry: null == rateEntry ? _self.rateEntry : rateEntry // ignore: cast_nullable_to_non_nullable
as RateEntry,closingCostMinor: null == closingCostMinor ? _self.closingCostMinor : closingCostMinor // ignore: cast_nullable_to_non_nullable
as int,lateFeeKind: null == lateFeeKind ? _self.lateFeeKind : lateFeeKind // ignore: cast_nullable_to_non_nullable
as LateFeeKind,lateFeeBp: null == lateFeeBp ? _self.lateFeeBp : lateFeeBp // ignore: cast_nullable_to_non_nullable
as int,lateFeeMinor: null == lateFeeMinor ? _self.lateFeeMinor : lateFeeMinor // ignore: cast_nullable_to_non_nullable
as int,lateGraceDays: null == lateGraceDays ? _self.lateGraceDays : lateGraceDays // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyBp: null == prepayPenaltyBp ? _self.prepayPenaltyBp : prepayPenaltyBp // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyMonths: freezed == prepayPenaltyMonths ? _self.prepayPenaltyMonths : prepayPenaltyMonths // ignore: cast_nullable_to_non_nullable
as int?,collateralKind: null == collateralKind ? _self.collateralKind : collateralKind // ignore: cast_nullable_to_non_nullable
as CollateralKind,collateralNote: freezed == collateralNote ? _self.collateralNote : collateralNote // ignore: cast_nullable_to_non_nullable
as String?,cardAccountId: freezed == cardAccountId ? _self.cardAccountId : cardAccountId // ignore: cast_nullable_to_non_nullable
as String?,cardPlanKind: freezed == cardPlanKind ? _self.cardPlanKind : cardPlanKind // ignore: cast_nullable_to_non_nullable
as CardPlanKind?,disbursementAccountId: freezed == disbursementAccountId ? _self.disbursementAccountId : disbursementAccountId // ignore: cast_nullable_to_non_nullable
as String?,purchaseCategoryId: freezed == purchaseCategoryId ? _self.purchaseCategoryId : purchaseCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$LoanInstallment {

 String get id; String get loanId; int get seq; String get dueOn; int get principalMinor; int get interestMinor; int get feeMinor; int get insuranceMinor; int get paidMinor; InstallmentStatus get status;/// Card plan row the user undid: it is not posted by itself again (and
/// holds back the later ones) until it is paid by hand.
 bool get autoPostSkipped;
/// Create a copy of LoanInstallment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanInstallmentCopyWith<LoanInstallment> get copyWith => _$LoanInstallmentCopyWithImpl<LoanInstallment>(this as LoanInstallment, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanInstallment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanInstallment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.seq, _this.seq) || other.seq == _this.seq)&&(identical(other.dueOn, _this.dueOn) || other.dueOn == _this.dueOn)&&(identical(other.principalMinor, _this.principalMinor) || other.principalMinor == _this.principalMinor)&&(identical(other.interestMinor, _this.interestMinor) || other.interestMinor == _this.interestMinor)&&(identical(other.feeMinor, _this.feeMinor) || other.feeMinor == _this.feeMinor)&&(identical(other.insuranceMinor, _this.insuranceMinor) || other.insuranceMinor == _this.insuranceMinor)&&(identical(other.paidMinor, _this.paidMinor) || other.paidMinor == _this.paidMinor)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.autoPostSkipped, _this.autoPostSkipped) || other.autoPostSkipped == _this.autoPostSkipped));
}


@override
int get hashCode {
  final _this = this as LoanInstallment;
  return Object.hash(runtimeType,_this.id,_this.loanId,_this.seq,_this.dueOn,_this.principalMinor,_this.interestMinor,_this.feeMinor,_this.insuranceMinor,_this.paidMinor,_this.status,_this.autoPostSkipped);
}

@override
String toString() {
  final _this = this as LoanInstallment;
  return 'LoanInstallment(id: ${_this.id}, loanId: ${_this.loanId}, seq: ${_this.seq}, dueOn: ${_this.dueOn}, principalMinor: ${_this.principalMinor}, interestMinor: ${_this.interestMinor}, feeMinor: ${_this.feeMinor}, insuranceMinor: ${_this.insuranceMinor}, paidMinor: ${_this.paidMinor}, status: ${_this.status}, autoPostSkipped: ${_this.autoPostSkipped})';
}


}

/// @nodoc
abstract mixin class $LoanInstallmentCopyWith<$Res>  {
  factory $LoanInstallmentCopyWith(LoanInstallment value, $Res Function(LoanInstallment) _then) = _$LoanInstallmentCopyWithImpl;
@useResult
$Res call({
 String id, String loanId, int seq, String dueOn, int principalMinor, int interestMinor, int feeMinor, int insuranceMinor, int paidMinor, InstallmentStatus status, bool autoPostSkipped
});




}
/// @nodoc
class _$LoanInstallmentCopyWithImpl<$Res>
    implements $LoanInstallmentCopyWith<$Res> {
  _$LoanInstallmentCopyWithImpl(this._self, this._then);

  final LoanInstallment _self;
  final $Res Function(LoanInstallment) _then;

/// Create a copy of LoanInstallment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? loanId = null,Object? seq = null,Object? dueOn = null,Object? principalMinor = null,Object? interestMinor = null,Object? feeMinor = null,Object? insuranceMinor = null,Object? paidMinor = null,Object? status = null,Object? autoPostSkipped = null,}) {
  return _then(LoanInstallment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,dueOn: null == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as String,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestMinor: null == interestMinor ? _self.interestMinor : interestMinor // ignore: cast_nullable_to_non_nullable
as int,feeMinor: null == feeMinor ? _self.feeMinor : feeMinor // ignore: cast_nullable_to_non_nullable
as int,insuranceMinor: null == insuranceMinor ? _self.insuranceMinor : insuranceMinor // ignore: cast_nullable_to_non_nullable
as int,paidMinor: null == paidMinor ? _self.paidMinor : paidMinor // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InstallmentStatus,autoPostSkipped: null == autoPostSkipped ? _self.autoPostSkipped : autoPostSkipped // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanInstallment].
extension LoanInstallmentPatterns on LoanInstallment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanInstallment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanInstallment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanInstallment value)  $default,){
final _that = this;
switch (_that) {
case _LoanInstallment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanInstallment value)?  $default,){
final _that = this;
switch (_that) {
case _LoanInstallment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String loanId,  int seq,  String dueOn,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor,  int paidMinor,  InstallmentStatus status,  bool autoPostSkipped)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanInstallment() when $default != null:
return $default(_that.id,_that.loanId,_that.seq,_that.dueOn,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor,_that.paidMinor,_that.status,_that.autoPostSkipped);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String loanId,  int seq,  String dueOn,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor,  int paidMinor,  InstallmentStatus status,  bool autoPostSkipped)  $default,) {final _that = this;
switch (_that) {
case _LoanInstallment():
return $default(_that.id,_that.loanId,_that.seq,_that.dueOn,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor,_that.paidMinor,_that.status,_that.autoPostSkipped);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String loanId,  int seq,  String dueOn,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor,  int paidMinor,  InstallmentStatus status,  bool autoPostSkipped)?  $default,) {final _that = this;
switch (_that) {
case _LoanInstallment() when $default != null:
return $default(_that.id,_that.loanId,_that.seq,_that.dueOn,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor,_that.paidMinor,_that.status,_that.autoPostSkipped);case _:
  return null;

}
}

}

/// @nodoc


class _LoanInstallment extends LoanInstallment {
  const _LoanInstallment({required this.id, required this.loanId, required this.seq, required this.dueOn, required this.principalMinor, required this.interestMinor, this.feeMinor = 0, this.insuranceMinor = 0, this.paidMinor = 0, required this.status, this.autoPostSkipped = false}): super._();
  

@override final  String id;
@override final  String loanId;
@override final  int seq;
@override final  String dueOn;
@override final  int principalMinor;
@override final  int interestMinor;
@override@JsonKey() final  int feeMinor;
@override@JsonKey() final  int insuranceMinor;
@override@JsonKey() final  int paidMinor;
@override final  InstallmentStatus status;
/// Card plan row the user undid: it is not posted by itself again (and
/// holds back the later ones) until it is paid by hand.
@override@JsonKey() final  bool autoPostSkipped;

/// Create a copy of LoanInstallment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanInstallmentCopyWith<_LoanInstallment> get copyWith => __$LoanInstallmentCopyWithImpl<_LoanInstallment>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanInstallment&&(identical(other.id, id) || other.id == id)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.seq, seq) || other.seq == seq)&&(identical(other.dueOn, dueOn) || other.dueOn == dueOn)&&(identical(other.principalMinor, principalMinor) || other.principalMinor == principalMinor)&&(identical(other.interestMinor, interestMinor) || other.interestMinor == interestMinor)&&(identical(other.feeMinor, feeMinor) || other.feeMinor == feeMinor)&&(identical(other.insuranceMinor, insuranceMinor) || other.insuranceMinor == insuranceMinor)&&(identical(other.paidMinor, paidMinor) || other.paidMinor == paidMinor)&&(identical(other.status, status) || other.status == status)&&(identical(other.autoPostSkipped, autoPostSkipped) || other.autoPostSkipped == autoPostSkipped));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,loanId,seq,dueOn,principalMinor,interestMinor,feeMinor,insuranceMinor,paidMinor,status,autoPostSkipped);
}

@override
String toString() {
    return 'LoanInstallment(id: $id, loanId: $loanId, seq: $seq, dueOn: $dueOn, principalMinor: $principalMinor, interestMinor: $interestMinor, feeMinor: $feeMinor, insuranceMinor: $insuranceMinor, paidMinor: $paidMinor, status: $status, autoPostSkipped: $autoPostSkipped)';
}


}

/// @nodoc
abstract mixin class _$LoanInstallmentCopyWith<$Res> implements $LoanInstallmentCopyWith<$Res> {
  factory _$LoanInstallmentCopyWith(_LoanInstallment value, $Res Function(_LoanInstallment) _then) = __$LoanInstallmentCopyWithImpl;
@override @useResult
$Res call({
 String id, String loanId, int seq, String dueOn, int principalMinor, int interestMinor, int feeMinor, int insuranceMinor, int paidMinor, InstallmentStatus status, bool autoPostSkipped
});




}
/// @nodoc
class __$LoanInstallmentCopyWithImpl<$Res>
    implements _$LoanInstallmentCopyWith<$Res> {
  __$LoanInstallmentCopyWithImpl(this._self, this._then);

  final _LoanInstallment _self;
  final $Res Function(_LoanInstallment) _then;

/// Create a copy of LoanInstallment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? loanId = null,Object? seq = null,Object? dueOn = null,Object? principalMinor = null,Object? interestMinor = null,Object? feeMinor = null,Object? insuranceMinor = null,Object? paidMinor = null,Object? status = null,Object? autoPostSkipped = null,}) {
  return _then(_LoanInstallment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,seq: null == seq ? _self.seq : seq // ignore: cast_nullable_to_non_nullable
as int,dueOn: null == dueOn ? _self.dueOn : dueOn // ignore: cast_nullable_to_non_nullable
as String,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestMinor: null == interestMinor ? _self.interestMinor : interestMinor // ignore: cast_nullable_to_non_nullable
as int,feeMinor: null == feeMinor ? _self.feeMinor : feeMinor // ignore: cast_nullable_to_non_nullable
as int,insuranceMinor: null == insuranceMinor ? _self.insuranceMinor : insuranceMinor // ignore: cast_nullable_to_non_nullable
as int,paidMinor: null == paidMinor ? _self.paidMinor : paidMinor // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InstallmentStatus,autoPostSkipped: null == autoPostSkipped ? _self.autoPostSkipped : autoPostSkipped // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$LoanPayment {

 String get id; String get loanId; String? get installmentId; String get paidOn; String? get principalTxId; String? get interestTxId; String? get feeTxId; String? get insuranceTxId; LoanPaymentKind get kind;/// Amounts applied by this payment, in the loan currency.
 int get principalMinor; int get interestMinor; int get feeMinor; int get insuranceMinor;
/// Create a copy of LoanPayment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanPaymentCopyWith<LoanPayment> get copyWith => _$LoanPaymentCopyWithImpl<LoanPayment>(this as LoanPayment, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanPayment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanPayment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.installmentId, _this.installmentId) || other.installmentId == _this.installmentId)&&(identical(other.paidOn, _this.paidOn) || other.paidOn == _this.paidOn)&&(identical(other.principalTxId, _this.principalTxId) || other.principalTxId == _this.principalTxId)&&(identical(other.interestTxId, _this.interestTxId) || other.interestTxId == _this.interestTxId)&&(identical(other.feeTxId, _this.feeTxId) || other.feeTxId == _this.feeTxId)&&(identical(other.insuranceTxId, _this.insuranceTxId) || other.insuranceTxId == _this.insuranceTxId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.principalMinor, _this.principalMinor) || other.principalMinor == _this.principalMinor)&&(identical(other.interestMinor, _this.interestMinor) || other.interestMinor == _this.interestMinor)&&(identical(other.feeMinor, _this.feeMinor) || other.feeMinor == _this.feeMinor)&&(identical(other.insuranceMinor, _this.insuranceMinor) || other.insuranceMinor == _this.insuranceMinor));
}


@override
int get hashCode {
  final _this = this as LoanPayment;
  return Object.hash(runtimeType,_this.id,_this.loanId,_this.installmentId,_this.paidOn,_this.principalTxId,_this.interestTxId,_this.feeTxId,_this.insuranceTxId,_this.kind,_this.principalMinor,_this.interestMinor,_this.feeMinor,_this.insuranceMinor);
}

@override
String toString() {
  final _this = this as LoanPayment;
  return 'LoanPayment(id: ${_this.id}, loanId: ${_this.loanId}, installmentId: ${_this.installmentId}, paidOn: ${_this.paidOn}, principalTxId: ${_this.principalTxId}, interestTxId: ${_this.interestTxId}, feeTxId: ${_this.feeTxId}, insuranceTxId: ${_this.insuranceTxId}, kind: ${_this.kind}, principalMinor: ${_this.principalMinor}, interestMinor: ${_this.interestMinor}, feeMinor: ${_this.feeMinor}, insuranceMinor: ${_this.insuranceMinor})';
}


}

/// @nodoc
abstract mixin class $LoanPaymentCopyWith<$Res>  {
  factory $LoanPaymentCopyWith(LoanPayment value, $Res Function(LoanPayment) _then) = _$LoanPaymentCopyWithImpl;
@useResult
$Res call({
 String id, String loanId, String? installmentId, String paidOn, String? principalTxId, String? interestTxId, String? feeTxId, String? insuranceTxId, LoanPaymentKind kind, int principalMinor, int interestMinor, int feeMinor, int insuranceMinor
});




}
/// @nodoc
class _$LoanPaymentCopyWithImpl<$Res>
    implements $LoanPaymentCopyWith<$Res> {
  _$LoanPaymentCopyWithImpl(this._self, this._then);

  final LoanPayment _self;
  final $Res Function(LoanPayment) _then;

/// Create a copy of LoanPayment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? loanId = null,Object? installmentId = freezed,Object? paidOn = null,Object? principalTxId = freezed,Object? interestTxId = freezed,Object? feeTxId = freezed,Object? insuranceTxId = freezed,Object? kind = null,Object? principalMinor = null,Object? interestMinor = null,Object? feeMinor = null,Object? insuranceMinor = null,}) {
  return _then(LoanPayment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,installmentId: freezed == installmentId ? _self.installmentId : installmentId // ignore: cast_nullable_to_non_nullable
as String?,paidOn: null == paidOn ? _self.paidOn : paidOn // ignore: cast_nullable_to_non_nullable
as String,principalTxId: freezed == principalTxId ? _self.principalTxId : principalTxId // ignore: cast_nullable_to_non_nullable
as String?,interestTxId: freezed == interestTxId ? _self.interestTxId : interestTxId // ignore: cast_nullable_to_non_nullable
as String?,feeTxId: freezed == feeTxId ? _self.feeTxId : feeTxId // ignore: cast_nullable_to_non_nullable
as String?,insuranceTxId: freezed == insuranceTxId ? _self.insuranceTxId : insuranceTxId // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as LoanPaymentKind,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestMinor: null == interestMinor ? _self.interestMinor : interestMinor // ignore: cast_nullable_to_non_nullable
as int,feeMinor: null == feeMinor ? _self.feeMinor : feeMinor // ignore: cast_nullable_to_non_nullable
as int,insuranceMinor: null == insuranceMinor ? _self.insuranceMinor : insuranceMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanPayment].
extension LoanPaymentPatterns on LoanPayment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanPayment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanPayment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanPayment value)  $default,){
final _that = this;
switch (_that) {
case _LoanPayment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanPayment value)?  $default,){
final _that = this;
switch (_that) {
case _LoanPayment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String loanId,  String? installmentId,  String paidOn,  String? principalTxId,  String? interestTxId,  String? feeTxId,  String? insuranceTxId,  LoanPaymentKind kind,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanPayment() when $default != null:
return $default(_that.id,_that.loanId,_that.installmentId,_that.paidOn,_that.principalTxId,_that.interestTxId,_that.feeTxId,_that.insuranceTxId,_that.kind,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String loanId,  String? installmentId,  String paidOn,  String? principalTxId,  String? interestTxId,  String? feeTxId,  String? insuranceTxId,  LoanPaymentKind kind,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor)  $default,) {final _that = this;
switch (_that) {
case _LoanPayment():
return $default(_that.id,_that.loanId,_that.installmentId,_that.paidOn,_that.principalTxId,_that.interestTxId,_that.feeTxId,_that.insuranceTxId,_that.kind,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String loanId,  String? installmentId,  String paidOn,  String? principalTxId,  String? interestTxId,  String? feeTxId,  String? insuranceTxId,  LoanPaymentKind kind,  int principalMinor,  int interestMinor,  int feeMinor,  int insuranceMinor)?  $default,) {final _that = this;
switch (_that) {
case _LoanPayment() when $default != null:
return $default(_that.id,_that.loanId,_that.installmentId,_that.paidOn,_that.principalTxId,_that.interestTxId,_that.feeTxId,_that.insuranceTxId,_that.kind,_that.principalMinor,_that.interestMinor,_that.feeMinor,_that.insuranceMinor);case _:
  return null;

}
}

}

/// @nodoc


class _LoanPayment implements LoanPayment {
  const _LoanPayment({required this.id, required this.loanId, this.installmentId, required this.paidOn, this.principalTxId, this.interestTxId, this.feeTxId, this.insuranceTxId, required this.kind, this.principalMinor = 0, this.interestMinor = 0, this.feeMinor = 0, this.insuranceMinor = 0});
  

@override final  String id;
@override final  String loanId;
@override final  String? installmentId;
@override final  String paidOn;
@override final  String? principalTxId;
@override final  String? interestTxId;
@override final  String? feeTxId;
@override final  String? insuranceTxId;
@override final  LoanPaymentKind kind;
/// Amounts applied by this payment, in the loan currency.
@override@JsonKey() final  int principalMinor;
@override@JsonKey() final  int interestMinor;
@override@JsonKey() final  int feeMinor;
@override@JsonKey() final  int insuranceMinor;

/// Create a copy of LoanPayment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanPaymentCopyWith<_LoanPayment> get copyWith => __$LoanPaymentCopyWithImpl<_LoanPayment>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanPayment&&(identical(other.id, id) || other.id == id)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.installmentId, installmentId) || other.installmentId == installmentId)&&(identical(other.paidOn, paidOn) || other.paidOn == paidOn)&&(identical(other.principalTxId, principalTxId) || other.principalTxId == principalTxId)&&(identical(other.interestTxId, interestTxId) || other.interestTxId == interestTxId)&&(identical(other.feeTxId, feeTxId) || other.feeTxId == feeTxId)&&(identical(other.insuranceTxId, insuranceTxId) || other.insuranceTxId == insuranceTxId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.principalMinor, principalMinor) || other.principalMinor == principalMinor)&&(identical(other.interestMinor, interestMinor) || other.interestMinor == interestMinor)&&(identical(other.feeMinor, feeMinor) || other.feeMinor == feeMinor)&&(identical(other.insuranceMinor, insuranceMinor) || other.insuranceMinor == insuranceMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,loanId,installmentId,paidOn,principalTxId,interestTxId,feeTxId,insuranceTxId,kind,principalMinor,interestMinor,feeMinor,insuranceMinor);
}

@override
String toString() {
    return 'LoanPayment(id: $id, loanId: $loanId, installmentId: $installmentId, paidOn: $paidOn, principalTxId: $principalTxId, interestTxId: $interestTxId, feeTxId: $feeTxId, insuranceTxId: $insuranceTxId, kind: $kind, principalMinor: $principalMinor, interestMinor: $interestMinor, feeMinor: $feeMinor, insuranceMinor: $insuranceMinor)';
}


}

/// @nodoc
abstract mixin class _$LoanPaymentCopyWith<$Res> implements $LoanPaymentCopyWith<$Res> {
  factory _$LoanPaymentCopyWith(_LoanPayment value, $Res Function(_LoanPayment) _then) = __$LoanPaymentCopyWithImpl;
@override @useResult
$Res call({
 String id, String loanId, String? installmentId, String paidOn, String? principalTxId, String? interestTxId, String? feeTxId, String? insuranceTxId, LoanPaymentKind kind, int principalMinor, int interestMinor, int feeMinor, int insuranceMinor
});




}
/// @nodoc
class __$LoanPaymentCopyWithImpl<$Res>
    implements _$LoanPaymentCopyWith<$Res> {
  __$LoanPaymentCopyWithImpl(this._self, this._then);

  final _LoanPayment _self;
  final $Res Function(_LoanPayment) _then;

/// Create a copy of LoanPayment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? loanId = null,Object? installmentId = freezed,Object? paidOn = null,Object? principalTxId = freezed,Object? interestTxId = freezed,Object? feeTxId = freezed,Object? insuranceTxId = freezed,Object? kind = null,Object? principalMinor = null,Object? interestMinor = null,Object? feeMinor = null,Object? insuranceMinor = null,}) {
  return _then(_LoanPayment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,loanId: null == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String,installmentId: freezed == installmentId ? _self.installmentId : installmentId // ignore: cast_nullable_to_non_nullable
as String?,paidOn: null == paidOn ? _self.paidOn : paidOn // ignore: cast_nullable_to_non_nullable
as String,principalTxId: freezed == principalTxId ? _self.principalTxId : principalTxId // ignore: cast_nullable_to_non_nullable
as String?,interestTxId: freezed == interestTxId ? _self.interestTxId : interestTxId // ignore: cast_nullable_to_non_nullable
as String?,feeTxId: freezed == feeTxId ? _self.feeTxId : feeTxId // ignore: cast_nullable_to_non_nullable
as String?,insuranceTxId: freezed == insuranceTxId ? _self.insuranceTxId : insuranceTxId // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as LoanPaymentKind,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestMinor: null == interestMinor ? _self.interestMinor : interestMinor // ignore: cast_nullable_to_non_nullable
as int,feeMinor: null == feeMinor ? _self.feeMinor : feeMinor // ignore: cast_nullable_to_non_nullable
as int,insuranceMinor: null == insuranceMinor ? _self.insuranceMinor : insuranceMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$LoanDraft {

 String? get id; String get name; LoanDirection get direction; String? get counterpartyName; String get currencyCode; int get principalMinor; int get interestRateBp; InterestMethod get interestMethod; int? get termCount; LoanFrequency get frequency; int? get intervalDays; String get startOn; String? get firstDueOn; String? get paymentAccountId; String? get notes; bool get recordDisbursement; int? get disbursementAccountAmountMinor; int get alreadyPaidCount; RateEntry get rateEntry; int get closingCostMinor; LateFeeKind get lateFeeKind; int get lateFeeBp; int get lateFeeMinor; int get lateGraceDays; int get prepayPenaltyBp; int? get prepayPenaltyMonths; CollateralKind get collateralKind; String? get collateralNote; List<LoanInsuranceDraft> get insurances; List<LoanGuaranteeDraft> get guarantees;/// Card plan: the `creditCard` account that collects the installments
/// (must equal [paymentAccountId]) and the plan kind; both or neither.
 String? get cardAccountId; CardPlanKind? get cardPlanKind;/// Account that receives the disbursement; null = [paymentAccountId].
/// Required (and not the card) for a [CardPlanKind.extraFinancing] that
/// records its disbursement.
 String? get disbursementAccountId;/// Expense category of the purchase; only (and required) for
/// [CardPlanKind.installmentPurchase].
 String? get purchaseCategoryId;
/// Create a copy of LoanDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoanDraftCopyWith<LoanDraft> get copyWith => _$LoanDraftCopyWithImpl<LoanDraft>(this as LoanDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoanDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoanDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.direction, _this.direction) || other.direction == _this.direction)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.principalMinor, _this.principalMinor) || other.principalMinor == _this.principalMinor)&&(identical(other.interestRateBp, _this.interestRateBp) || other.interestRateBp == _this.interestRateBp)&&(identical(other.interestMethod, _this.interestMethod) || other.interestMethod == _this.interestMethod)&&(identical(other.termCount, _this.termCount) || other.termCount == _this.termCount)&&(identical(other.frequency, _this.frequency) || other.frequency == _this.frequency)&&(identical(other.intervalDays, _this.intervalDays) || other.intervalDays == _this.intervalDays)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.firstDueOn, _this.firstDueOn) || other.firstDueOn == _this.firstDueOn)&&(identical(other.paymentAccountId, _this.paymentAccountId) || other.paymentAccountId == _this.paymentAccountId)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.recordDisbursement, _this.recordDisbursement) || other.recordDisbursement == _this.recordDisbursement)&&(identical(other.disbursementAccountAmountMinor, _this.disbursementAccountAmountMinor) || other.disbursementAccountAmountMinor == _this.disbursementAccountAmountMinor)&&(identical(other.alreadyPaidCount, _this.alreadyPaidCount) || other.alreadyPaidCount == _this.alreadyPaidCount)&&(identical(other.rateEntry, _this.rateEntry) || other.rateEntry == _this.rateEntry)&&(identical(other.closingCostMinor, _this.closingCostMinor) || other.closingCostMinor == _this.closingCostMinor)&&(identical(other.lateFeeKind, _this.lateFeeKind) || other.lateFeeKind == _this.lateFeeKind)&&(identical(other.lateFeeBp, _this.lateFeeBp) || other.lateFeeBp == _this.lateFeeBp)&&(identical(other.lateFeeMinor, _this.lateFeeMinor) || other.lateFeeMinor == _this.lateFeeMinor)&&(identical(other.lateGraceDays, _this.lateGraceDays) || other.lateGraceDays == _this.lateGraceDays)&&(identical(other.prepayPenaltyBp, _this.prepayPenaltyBp) || other.prepayPenaltyBp == _this.prepayPenaltyBp)&&(identical(other.prepayPenaltyMonths, _this.prepayPenaltyMonths) || other.prepayPenaltyMonths == _this.prepayPenaltyMonths)&&(identical(other.collateralKind, _this.collateralKind) || other.collateralKind == _this.collateralKind)&&(identical(other.collateralNote, _this.collateralNote) || other.collateralNote == _this.collateralNote)&&const DeepCollectionEquality().equals(other.insurances, _this.insurances)&&const DeepCollectionEquality().equals(other.guarantees, _this.guarantees)&&(identical(other.cardAccountId, _this.cardAccountId) || other.cardAccountId == _this.cardAccountId)&&(identical(other.cardPlanKind, _this.cardPlanKind) || other.cardPlanKind == _this.cardPlanKind)&&(identical(other.disbursementAccountId, _this.disbursementAccountId) || other.disbursementAccountId == _this.disbursementAccountId)&&(identical(other.purchaseCategoryId, _this.purchaseCategoryId) || other.purchaseCategoryId == _this.purchaseCategoryId));
}


@override
int get hashCode {
  final _this = this as LoanDraft;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.direction,_this.counterpartyName,_this.currencyCode,_this.principalMinor,_this.interestRateBp,_this.interestMethod,_this.termCount,_this.frequency,_this.intervalDays,_this.startOn,_this.firstDueOn,_this.paymentAccountId,_this.notes,_this.recordDisbursement,_this.disbursementAccountAmountMinor,_this.alreadyPaidCount,_this.rateEntry,_this.closingCostMinor,_this.lateFeeKind,_this.lateFeeBp,_this.lateFeeMinor,_this.lateGraceDays,_this.prepayPenaltyBp,_this.prepayPenaltyMonths,_this.collateralKind,_this.collateralNote,const DeepCollectionEquality().hash(_this.insurances),const DeepCollectionEquality().hash(_this.guarantees),_this.cardAccountId,_this.cardPlanKind,_this.disbursementAccountId,_this.purchaseCategoryId]);
}

@override
String toString() {
  final _this = this as LoanDraft;
  return 'LoanDraft(id: ${_this.id}, name: ${_this.name}, direction: ${_this.direction}, counterpartyName: ${_this.counterpartyName}, currencyCode: ${_this.currencyCode}, principalMinor: ${_this.principalMinor}, interestRateBp: ${_this.interestRateBp}, interestMethod: ${_this.interestMethod}, termCount: ${_this.termCount}, frequency: ${_this.frequency}, intervalDays: ${_this.intervalDays}, startOn: ${_this.startOn}, firstDueOn: ${_this.firstDueOn}, paymentAccountId: ${_this.paymentAccountId}, notes: ${_this.notes}, recordDisbursement: ${_this.recordDisbursement}, disbursementAccountAmountMinor: ${_this.disbursementAccountAmountMinor}, alreadyPaidCount: ${_this.alreadyPaidCount}, rateEntry: ${_this.rateEntry}, closingCostMinor: ${_this.closingCostMinor}, lateFeeKind: ${_this.lateFeeKind}, lateFeeBp: ${_this.lateFeeBp}, lateFeeMinor: ${_this.lateFeeMinor}, lateGraceDays: ${_this.lateGraceDays}, prepayPenaltyBp: ${_this.prepayPenaltyBp}, prepayPenaltyMonths: ${_this.prepayPenaltyMonths}, collateralKind: ${_this.collateralKind}, collateralNote: ${_this.collateralNote}, insurances: ${_this.insurances}, guarantees: ${_this.guarantees}, cardAccountId: ${_this.cardAccountId}, cardPlanKind: ${_this.cardPlanKind}, disbursementAccountId: ${_this.disbursementAccountId}, purchaseCategoryId: ${_this.purchaseCategoryId})';
}


}

/// @nodoc
abstract mixin class $LoanDraftCopyWith<$Res>  {
  factory $LoanDraftCopyWith(LoanDraft value, $Res Function(LoanDraft) _then) = _$LoanDraftCopyWithImpl;
@useResult
$Res call({
 String? id, String name, LoanDirection direction, String? counterpartyName, String currencyCode, int principalMinor, int interestRateBp, InterestMethod interestMethod, int? termCount, LoanFrequency frequency, int? intervalDays, String startOn, String? firstDueOn, String? paymentAccountId, String? notes, bool recordDisbursement, int? disbursementAccountAmountMinor, int alreadyPaidCount, RateEntry rateEntry, int closingCostMinor, LateFeeKind lateFeeKind, int lateFeeBp, int lateFeeMinor, int lateGraceDays, int prepayPenaltyBp, int? prepayPenaltyMonths, CollateralKind collateralKind, String? collateralNote, List<LoanInsuranceDraft> insurances, List<LoanGuaranteeDraft> guarantees, String? cardAccountId, CardPlanKind? cardPlanKind, String? disbursementAccountId, String? purchaseCategoryId
});




}
/// @nodoc
class _$LoanDraftCopyWithImpl<$Res>
    implements $LoanDraftCopyWith<$Res> {
  _$LoanDraftCopyWithImpl(this._self, this._then);

  final LoanDraft _self;
  final $Res Function(LoanDraft) _then;

/// Create a copy of LoanDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? direction = null,Object? counterpartyName = freezed,Object? currencyCode = null,Object? principalMinor = null,Object? interestRateBp = null,Object? interestMethod = null,Object? termCount = freezed,Object? frequency = null,Object? intervalDays = freezed,Object? startOn = null,Object? firstDueOn = freezed,Object? paymentAccountId = freezed,Object? notes = freezed,Object? recordDisbursement = null,Object? disbursementAccountAmountMinor = freezed,Object? alreadyPaidCount = null,Object? rateEntry = null,Object? closingCostMinor = null,Object? lateFeeKind = null,Object? lateFeeBp = null,Object? lateFeeMinor = null,Object? lateGraceDays = null,Object? prepayPenaltyBp = null,Object? prepayPenaltyMonths = freezed,Object? collateralKind = null,Object? collateralNote = freezed,Object? insurances = null,Object? guarantees = null,Object? cardAccountId = freezed,Object? cardPlanKind = freezed,Object? disbursementAccountId = freezed,Object? purchaseCategoryId = freezed,}) {
  return _then(LoanDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as LoanDirection,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestRateBp: null == interestRateBp ? _self.interestRateBp : interestRateBp // ignore: cast_nullable_to_non_nullable
as int,interestMethod: null == interestMethod ? _self.interestMethod : interestMethod // ignore: cast_nullable_to_non_nullable
as InterestMethod,termCount: freezed == termCount ? _self.termCount : termCount // ignore: cast_nullable_to_non_nullable
as int?,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as LoanFrequency,intervalDays: freezed == intervalDays ? _self.intervalDays : intervalDays // ignore: cast_nullable_to_non_nullable
as int?,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,firstDueOn: freezed == firstDueOn ? _self.firstDueOn : firstDueOn // ignore: cast_nullable_to_non_nullable
as String?,paymentAccountId: freezed == paymentAccountId ? _self.paymentAccountId : paymentAccountId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,recordDisbursement: null == recordDisbursement ? _self.recordDisbursement : recordDisbursement // ignore: cast_nullable_to_non_nullable
as bool,disbursementAccountAmountMinor: freezed == disbursementAccountAmountMinor ? _self.disbursementAccountAmountMinor : disbursementAccountAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,alreadyPaidCount: null == alreadyPaidCount ? _self.alreadyPaidCount : alreadyPaidCount // ignore: cast_nullable_to_non_nullable
as int,rateEntry: null == rateEntry ? _self.rateEntry : rateEntry // ignore: cast_nullable_to_non_nullable
as RateEntry,closingCostMinor: null == closingCostMinor ? _self.closingCostMinor : closingCostMinor // ignore: cast_nullable_to_non_nullable
as int,lateFeeKind: null == lateFeeKind ? _self.lateFeeKind : lateFeeKind // ignore: cast_nullable_to_non_nullable
as LateFeeKind,lateFeeBp: null == lateFeeBp ? _self.lateFeeBp : lateFeeBp // ignore: cast_nullable_to_non_nullable
as int,lateFeeMinor: null == lateFeeMinor ? _self.lateFeeMinor : lateFeeMinor // ignore: cast_nullable_to_non_nullable
as int,lateGraceDays: null == lateGraceDays ? _self.lateGraceDays : lateGraceDays // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyBp: null == prepayPenaltyBp ? _self.prepayPenaltyBp : prepayPenaltyBp // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyMonths: freezed == prepayPenaltyMonths ? _self.prepayPenaltyMonths : prepayPenaltyMonths // ignore: cast_nullable_to_non_nullable
as int?,collateralKind: null == collateralKind ? _self.collateralKind : collateralKind // ignore: cast_nullable_to_non_nullable
as CollateralKind,collateralNote: freezed == collateralNote ? _self.collateralNote : collateralNote // ignore: cast_nullable_to_non_nullable
as String?,insurances: null == insurances ? _self.insurances : insurances // ignore: cast_nullable_to_non_nullable
as List<LoanInsuranceDraft>,guarantees: null == guarantees ? _self.guarantees : guarantees // ignore: cast_nullable_to_non_nullable
as List<LoanGuaranteeDraft>,cardAccountId: freezed == cardAccountId ? _self.cardAccountId : cardAccountId // ignore: cast_nullable_to_non_nullable
as String?,cardPlanKind: freezed == cardPlanKind ? _self.cardPlanKind : cardPlanKind // ignore: cast_nullable_to_non_nullable
as CardPlanKind?,disbursementAccountId: freezed == disbursementAccountId ? _self.disbursementAccountId : disbursementAccountId // ignore: cast_nullable_to_non_nullable
as String?,purchaseCategoryId: freezed == purchaseCategoryId ? _self.purchaseCategoryId : purchaseCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LoanDraft].
extension LoanDraftPatterns on LoanDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoanDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoanDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoanDraft value)  $default,){
final _that = this;
switch (_that) {
case _LoanDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoanDraft value)?  $default,){
final _that = this;
switch (_that) {
case _LoanDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String name,  LoanDirection direction,  String? counterpartyName,  String currencyCode,  int principalMinor,  int interestRateBp,  InterestMethod interestMethod,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String startOn,  String? firstDueOn,  String? paymentAccountId,  String? notes,  bool recordDisbursement,  int? disbursementAccountAmountMinor,  int alreadyPaidCount,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  List<LoanInsuranceDraft> insurances,  List<LoanGuaranteeDraft> guarantees,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoanDraft() when $default != null:
return $default(_that.id,_that.name,_that.direction,_that.counterpartyName,_that.currencyCode,_that.principalMinor,_that.interestRateBp,_that.interestMethod,_that.termCount,_that.frequency,_that.intervalDays,_that.startOn,_that.firstDueOn,_that.paymentAccountId,_that.notes,_that.recordDisbursement,_that.disbursementAccountAmountMinor,_that.alreadyPaidCount,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.insurances,_that.guarantees,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String name,  LoanDirection direction,  String? counterpartyName,  String currencyCode,  int principalMinor,  int interestRateBp,  InterestMethod interestMethod,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String startOn,  String? firstDueOn,  String? paymentAccountId,  String? notes,  bool recordDisbursement,  int? disbursementAccountAmountMinor,  int alreadyPaidCount,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  List<LoanInsuranceDraft> insurances,  List<LoanGuaranteeDraft> guarantees,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)  $default,) {final _that = this;
switch (_that) {
case _LoanDraft():
return $default(_that.id,_that.name,_that.direction,_that.counterpartyName,_that.currencyCode,_that.principalMinor,_that.interestRateBp,_that.interestMethod,_that.termCount,_that.frequency,_that.intervalDays,_that.startOn,_that.firstDueOn,_that.paymentAccountId,_that.notes,_that.recordDisbursement,_that.disbursementAccountAmountMinor,_that.alreadyPaidCount,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.insurances,_that.guarantees,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String name,  LoanDirection direction,  String? counterpartyName,  String currencyCode,  int principalMinor,  int interestRateBp,  InterestMethod interestMethod,  int? termCount,  LoanFrequency frequency,  int? intervalDays,  String startOn,  String? firstDueOn,  String? paymentAccountId,  String? notes,  bool recordDisbursement,  int? disbursementAccountAmountMinor,  int alreadyPaidCount,  RateEntry rateEntry,  int closingCostMinor,  LateFeeKind lateFeeKind,  int lateFeeBp,  int lateFeeMinor,  int lateGraceDays,  int prepayPenaltyBp,  int? prepayPenaltyMonths,  CollateralKind collateralKind,  String? collateralNote,  List<LoanInsuranceDraft> insurances,  List<LoanGuaranteeDraft> guarantees,  String? cardAccountId,  CardPlanKind? cardPlanKind,  String? disbursementAccountId,  String? purchaseCategoryId)?  $default,) {final _that = this;
switch (_that) {
case _LoanDraft() when $default != null:
return $default(_that.id,_that.name,_that.direction,_that.counterpartyName,_that.currencyCode,_that.principalMinor,_that.interestRateBp,_that.interestMethod,_that.termCount,_that.frequency,_that.intervalDays,_that.startOn,_that.firstDueOn,_that.paymentAccountId,_that.notes,_that.recordDisbursement,_that.disbursementAccountAmountMinor,_that.alreadyPaidCount,_that.rateEntry,_that.closingCostMinor,_that.lateFeeKind,_that.lateFeeBp,_that.lateFeeMinor,_that.lateGraceDays,_that.prepayPenaltyBp,_that.prepayPenaltyMonths,_that.collateralKind,_that.collateralNote,_that.insurances,_that.guarantees,_that.cardAccountId,_that.cardPlanKind,_that.disbursementAccountId,_that.purchaseCategoryId);case _:
  return null;

}
}

}

/// @nodoc


class _LoanDraft implements LoanDraft {
  const _LoanDraft({this.id, required this.name, required this.direction, this.counterpartyName, required this.currencyCode, required this.principalMinor, required this.interestRateBp, required this.interestMethod, this.termCount, required this.frequency, this.intervalDays, required this.startOn, this.firstDueOn, this.paymentAccountId, this.notes, this.recordDisbursement = false, this.disbursementAccountAmountMinor, this.alreadyPaidCount = 0, this.rateEntry = RateEntry.annual, this.closingCostMinor = 0, this.lateFeeKind = LateFeeKind.none, this.lateFeeBp = 0, this.lateFeeMinor = 0, this.lateGraceDays = 0, this.prepayPenaltyBp = 0, this.prepayPenaltyMonths, this.collateralKind = CollateralKind.none, this.collateralNote,  List<LoanInsuranceDraft> insurances = const <LoanInsuranceDraft>[],  List<LoanGuaranteeDraft> guarantees = const <LoanGuaranteeDraft>[], this.cardAccountId, this.cardPlanKind, this.disbursementAccountId, this.purchaseCategoryId}): _insurances = insurances,_guarantees = guarantees;
  

@override final  String? id;
@override final  String name;
@override final  LoanDirection direction;
@override final  String? counterpartyName;
@override final  String currencyCode;
@override final  int principalMinor;
@override final  int interestRateBp;
@override final  InterestMethod interestMethod;
@override final  int? termCount;
@override final  LoanFrequency frequency;
@override final  int? intervalDays;
@override final  String startOn;
@override final  String? firstDueOn;
@override final  String? paymentAccountId;
@override final  String? notes;
@override@JsonKey() final  bool recordDisbursement;
@override final  int? disbursementAccountAmountMinor;
@override@JsonKey() final  int alreadyPaidCount;
@override@JsonKey() final  RateEntry rateEntry;
@override@JsonKey() final  int closingCostMinor;
@override@JsonKey() final  LateFeeKind lateFeeKind;
@override@JsonKey() final  int lateFeeBp;
@override@JsonKey() final  int lateFeeMinor;
@override@JsonKey() final  int lateGraceDays;
@override@JsonKey() final  int prepayPenaltyBp;
@override final  int? prepayPenaltyMonths;
@override@JsonKey() final  CollateralKind collateralKind;
@override final  String? collateralNote;
 final  List<LoanInsuranceDraft> _insurances;
@override@JsonKey() List<LoanInsuranceDraft> get insurances {
  if (_insurances is EqualUnmodifiableListView) return _insurances;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_insurances);
}

 final  List<LoanGuaranteeDraft> _guarantees;
@override@JsonKey() List<LoanGuaranteeDraft> get guarantees {
  if (_guarantees is EqualUnmodifiableListView) return _guarantees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_guarantees);
}

/// Card plan: the `creditCard` account that collects the installments
/// (must equal [paymentAccountId]) and the plan kind; both or neither.
@override final  String? cardAccountId;
@override final  CardPlanKind? cardPlanKind;
/// Account that receives the disbursement; null = [paymentAccountId].
/// Required (and not the card) for a [CardPlanKind.extraFinancing] that
/// records its disbursement.
@override final  String? disbursementAccountId;
/// Expense category of the purchase; only (and required) for
/// [CardPlanKind.installmentPurchase].
@override final  String? purchaseCategoryId;

/// Create a copy of LoanDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoanDraftCopyWith<_LoanDraft> get copyWith => __$LoanDraftCopyWithImpl<_LoanDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoanDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.direction, direction) || other.direction == direction)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.principalMinor, principalMinor) || other.principalMinor == principalMinor)&&(identical(other.interestRateBp, interestRateBp) || other.interestRateBp == interestRateBp)&&(identical(other.interestMethod, interestMethod) || other.interestMethod == interestMethod)&&(identical(other.termCount, termCount) || other.termCount == termCount)&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.intervalDays, intervalDays) || other.intervalDays == intervalDays)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.firstDueOn, firstDueOn) || other.firstDueOn == firstDueOn)&&(identical(other.paymentAccountId, paymentAccountId) || other.paymentAccountId == paymentAccountId)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.recordDisbursement, recordDisbursement) || other.recordDisbursement == recordDisbursement)&&(identical(other.disbursementAccountAmountMinor, disbursementAccountAmountMinor) || other.disbursementAccountAmountMinor == disbursementAccountAmountMinor)&&(identical(other.alreadyPaidCount, alreadyPaidCount) || other.alreadyPaidCount == alreadyPaidCount)&&(identical(other.rateEntry, rateEntry) || other.rateEntry == rateEntry)&&(identical(other.closingCostMinor, closingCostMinor) || other.closingCostMinor == closingCostMinor)&&(identical(other.lateFeeKind, lateFeeKind) || other.lateFeeKind == lateFeeKind)&&(identical(other.lateFeeBp, lateFeeBp) || other.lateFeeBp == lateFeeBp)&&(identical(other.lateFeeMinor, lateFeeMinor) || other.lateFeeMinor == lateFeeMinor)&&(identical(other.lateGraceDays, lateGraceDays) || other.lateGraceDays == lateGraceDays)&&(identical(other.prepayPenaltyBp, prepayPenaltyBp) || other.prepayPenaltyBp == prepayPenaltyBp)&&(identical(other.prepayPenaltyMonths, prepayPenaltyMonths) || other.prepayPenaltyMonths == prepayPenaltyMonths)&&(identical(other.collateralKind, collateralKind) || other.collateralKind == collateralKind)&&(identical(other.collateralNote, collateralNote) || other.collateralNote == collateralNote)&&const DeepCollectionEquality().equals(other.insurances, _insurances)&&const DeepCollectionEquality().equals(other.guarantees, _guarantees)&&(identical(other.cardAccountId, cardAccountId) || other.cardAccountId == cardAccountId)&&(identical(other.cardPlanKind, cardPlanKind) || other.cardPlanKind == cardPlanKind)&&(identical(other.disbursementAccountId, disbursementAccountId) || other.disbursementAccountId == disbursementAccountId)&&(identical(other.purchaseCategoryId, purchaseCategoryId) || other.purchaseCategoryId == purchaseCategoryId));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,name,direction,counterpartyName,currencyCode,principalMinor,interestRateBp,interestMethod,termCount,frequency,intervalDays,startOn,firstDueOn,paymentAccountId,notes,recordDisbursement,disbursementAccountAmountMinor,alreadyPaidCount,rateEntry,closingCostMinor,lateFeeKind,lateFeeBp,lateFeeMinor,lateGraceDays,prepayPenaltyBp,prepayPenaltyMonths,collateralKind,collateralNote,const DeepCollectionEquality().hash(_insurances),const DeepCollectionEquality().hash(_guarantees),cardAccountId,cardPlanKind,disbursementAccountId,purchaseCategoryId]);
}

@override
String toString() {
    return 'LoanDraft(id: $id, name: $name, direction: $direction, counterpartyName: $counterpartyName, currencyCode: $currencyCode, principalMinor: $principalMinor, interestRateBp: $interestRateBp, interestMethod: $interestMethod, termCount: $termCount, frequency: $frequency, intervalDays: $intervalDays, startOn: $startOn, firstDueOn: $firstDueOn, paymentAccountId: $paymentAccountId, notes: $notes, recordDisbursement: $recordDisbursement, disbursementAccountAmountMinor: $disbursementAccountAmountMinor, alreadyPaidCount: $alreadyPaidCount, rateEntry: $rateEntry, closingCostMinor: $closingCostMinor, lateFeeKind: $lateFeeKind, lateFeeBp: $lateFeeBp, lateFeeMinor: $lateFeeMinor, lateGraceDays: $lateGraceDays, prepayPenaltyBp: $prepayPenaltyBp, prepayPenaltyMonths: $prepayPenaltyMonths, collateralKind: $collateralKind, collateralNote: $collateralNote, insurances: $insurances, guarantees: $guarantees, cardAccountId: $cardAccountId, cardPlanKind: $cardPlanKind, disbursementAccountId: $disbursementAccountId, purchaseCategoryId: $purchaseCategoryId)';
}


}

/// @nodoc
abstract mixin class _$LoanDraftCopyWith<$Res> implements $LoanDraftCopyWith<$Res> {
  factory _$LoanDraftCopyWith(_LoanDraft value, $Res Function(_LoanDraft) _then) = __$LoanDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, String name, LoanDirection direction, String? counterpartyName, String currencyCode, int principalMinor, int interestRateBp, InterestMethod interestMethod, int? termCount, LoanFrequency frequency, int? intervalDays, String startOn, String? firstDueOn, String? paymentAccountId, String? notes, bool recordDisbursement, int? disbursementAccountAmountMinor, int alreadyPaidCount, RateEntry rateEntry, int closingCostMinor, LateFeeKind lateFeeKind, int lateFeeBp, int lateFeeMinor, int lateGraceDays, int prepayPenaltyBp, int? prepayPenaltyMonths, CollateralKind collateralKind, String? collateralNote, List<LoanInsuranceDraft> insurances, List<LoanGuaranteeDraft> guarantees, String? cardAccountId, CardPlanKind? cardPlanKind, String? disbursementAccountId, String? purchaseCategoryId
});




}
/// @nodoc
class __$LoanDraftCopyWithImpl<$Res>
    implements _$LoanDraftCopyWith<$Res> {
  __$LoanDraftCopyWithImpl(this._self, this._then);

  final _LoanDraft _self;
  final $Res Function(_LoanDraft) _then;

/// Create a copy of LoanDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? direction = null,Object? counterpartyName = freezed,Object? currencyCode = null,Object? principalMinor = null,Object? interestRateBp = null,Object? interestMethod = null,Object? termCount = freezed,Object? frequency = null,Object? intervalDays = freezed,Object? startOn = null,Object? firstDueOn = freezed,Object? paymentAccountId = freezed,Object? notes = freezed,Object? recordDisbursement = null,Object? disbursementAccountAmountMinor = freezed,Object? alreadyPaidCount = null,Object? rateEntry = null,Object? closingCostMinor = null,Object? lateFeeKind = null,Object? lateFeeBp = null,Object? lateFeeMinor = null,Object? lateGraceDays = null,Object? prepayPenaltyBp = null,Object? prepayPenaltyMonths = freezed,Object? collateralKind = null,Object? collateralNote = freezed,Object? insurances = null,Object? guarantees = null,Object? cardAccountId = freezed,Object? cardPlanKind = freezed,Object? disbursementAccountId = freezed,Object? purchaseCategoryId = freezed,}) {
  return _then(_LoanDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,direction: null == direction ? _self.direction : direction // ignore: cast_nullable_to_non_nullable
as LoanDirection,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,principalMinor: null == principalMinor ? _self.principalMinor : principalMinor // ignore: cast_nullable_to_non_nullable
as int,interestRateBp: null == interestRateBp ? _self.interestRateBp : interestRateBp // ignore: cast_nullable_to_non_nullable
as int,interestMethod: null == interestMethod ? _self.interestMethod : interestMethod // ignore: cast_nullable_to_non_nullable
as InterestMethod,termCount: freezed == termCount ? _self.termCount : termCount // ignore: cast_nullable_to_non_nullable
as int?,frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as LoanFrequency,intervalDays: freezed == intervalDays ? _self.intervalDays : intervalDays // ignore: cast_nullable_to_non_nullable
as int?,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,firstDueOn: freezed == firstDueOn ? _self.firstDueOn : firstDueOn // ignore: cast_nullable_to_non_nullable
as String?,paymentAccountId: freezed == paymentAccountId ? _self.paymentAccountId : paymentAccountId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,recordDisbursement: null == recordDisbursement ? _self.recordDisbursement : recordDisbursement // ignore: cast_nullable_to_non_nullable
as bool,disbursementAccountAmountMinor: freezed == disbursementAccountAmountMinor ? _self.disbursementAccountAmountMinor : disbursementAccountAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,alreadyPaidCount: null == alreadyPaidCount ? _self.alreadyPaidCount : alreadyPaidCount // ignore: cast_nullable_to_non_nullable
as int,rateEntry: null == rateEntry ? _self.rateEntry : rateEntry // ignore: cast_nullable_to_non_nullable
as RateEntry,closingCostMinor: null == closingCostMinor ? _self.closingCostMinor : closingCostMinor // ignore: cast_nullable_to_non_nullable
as int,lateFeeKind: null == lateFeeKind ? _self.lateFeeKind : lateFeeKind // ignore: cast_nullable_to_non_nullable
as LateFeeKind,lateFeeBp: null == lateFeeBp ? _self.lateFeeBp : lateFeeBp // ignore: cast_nullable_to_non_nullable
as int,lateFeeMinor: null == lateFeeMinor ? _self.lateFeeMinor : lateFeeMinor // ignore: cast_nullable_to_non_nullable
as int,lateGraceDays: null == lateGraceDays ? _self.lateGraceDays : lateGraceDays // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyBp: null == prepayPenaltyBp ? _self.prepayPenaltyBp : prepayPenaltyBp // ignore: cast_nullable_to_non_nullable
as int,prepayPenaltyMonths: freezed == prepayPenaltyMonths ? _self.prepayPenaltyMonths : prepayPenaltyMonths // ignore: cast_nullable_to_non_nullable
as int?,collateralKind: null == collateralKind ? _self.collateralKind : collateralKind // ignore: cast_nullable_to_non_nullable
as CollateralKind,collateralNote: freezed == collateralNote ? _self.collateralNote : collateralNote // ignore: cast_nullable_to_non_nullable
as String?,insurances: null == insurances ? _self._insurances : insurances // ignore: cast_nullable_to_non_nullable
as List<LoanInsuranceDraft>,guarantees: null == guarantees ? _self._guarantees : guarantees // ignore: cast_nullable_to_non_nullable
as List<LoanGuaranteeDraft>,cardAccountId: freezed == cardAccountId ? _self.cardAccountId : cardAccountId // ignore: cast_nullable_to_non_nullable
as String?,cardPlanKind: freezed == cardPlanKind ? _self.cardPlanKind : cardPlanKind // ignore: cast_nullable_to_non_nullable
as CardPlanKind?,disbursementAccountId: freezed == disbursementAccountId ? _self.disbursementAccountId : disbursementAccountId // ignore: cast_nullable_to_non_nullable
as String?,purchaseCategoryId: freezed == purchaseCategoryId ? _self.purchaseCategoryId : purchaseCategoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
