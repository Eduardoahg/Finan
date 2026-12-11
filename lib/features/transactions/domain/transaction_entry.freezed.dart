// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TransactionEntry {

 String get id; TransactionKind get kind; TransactionStatus get status; DateTime get occurredAt; String get accountId; int get amountMinor; String get currencyCode; int get fxRateE8; int get baseAmountMinor; TransactionOrigin get origin; String? get toAccountId; int? get toAmountMinor; String? get toCurrencyCode; String? get categoryId; String? get incomeSourceId; String? get counterpartyId; String? get counterpartyName; PaymentMethod? get paymentMethod; String get description; String? get note; List<String> get tags; String? get externalRef; String? get recurringRuleId;/// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
 String? get recurringDueOn; String? get loanId;/// Goal of the live contribution backed by this transfer, if any. Such a
/// transfer is edited from the goal, not from the transactions list.
 String? get goalId;
/// Create a copy of TransactionEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionEntryCopyWith<TransactionEntry> get copyWith => _$TransactionEntryCopyWithImpl<TransactionEntry>(this as TransactionEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.fxRateE8, _this.fxRateE8) || other.fxRateE8 == _this.fxRateE8)&&(identical(other.baseAmountMinor, _this.baseAmountMinor) || other.baseAmountMinor == _this.baseAmountMinor)&&(identical(other.origin, _this.origin) || other.origin == _this.origin)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.toAmountMinor, _this.toAmountMinor) || other.toAmountMinor == _this.toAmountMinor)&&(identical(other.toCurrencyCode, _this.toCurrencyCode) || other.toCurrencyCode == _this.toCurrencyCode)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.incomeSourceId, _this.incomeSourceId) || other.incomeSourceId == _this.incomeSourceId)&&(identical(other.counterpartyId, _this.counterpartyId) || other.counterpartyId == _this.counterpartyId)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.externalRef, _this.externalRef) || other.externalRef == _this.externalRef)&&(identical(other.recurringRuleId, _this.recurringRuleId) || other.recurringRuleId == _this.recurringRuleId)&&(identical(other.recurringDueOn, _this.recurringDueOn) || other.recurringDueOn == _this.recurringDueOn)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId)&&(identical(other.goalId, _this.goalId) || other.goalId == _this.goalId));
}


@override
int get hashCode {
  final _this = this as TransactionEntry;
  return Object.hashAll([runtimeType,_this.id,_this.kind,_this.status,_this.occurredAt,_this.accountId,_this.amountMinor,_this.currencyCode,_this.fxRateE8,_this.baseAmountMinor,_this.origin,_this.toAccountId,_this.toAmountMinor,_this.toCurrencyCode,_this.categoryId,_this.incomeSourceId,_this.counterpartyId,_this.counterpartyName,_this.paymentMethod,_this.description,_this.note,const DeepCollectionEquality().hash(_this.tags),_this.externalRef,_this.recurringRuleId,_this.recurringDueOn,_this.loanId,_this.goalId]);
}

@override
String toString() {
  final _this = this as TransactionEntry;
  return 'TransactionEntry(id: ${_this.id}, kind: ${_this.kind}, status: ${_this.status}, occurredAt: ${_this.occurredAt}, accountId: ${_this.accountId}, amountMinor: ${_this.amountMinor}, currencyCode: ${_this.currencyCode}, fxRateE8: ${_this.fxRateE8}, baseAmountMinor: ${_this.baseAmountMinor}, origin: ${_this.origin}, toAccountId: ${_this.toAccountId}, toAmountMinor: ${_this.toAmountMinor}, toCurrencyCode: ${_this.toCurrencyCode}, categoryId: ${_this.categoryId}, incomeSourceId: ${_this.incomeSourceId}, counterpartyId: ${_this.counterpartyId}, counterpartyName: ${_this.counterpartyName}, paymentMethod: ${_this.paymentMethod}, description: ${_this.description}, note: ${_this.note}, tags: ${_this.tags}, externalRef: ${_this.externalRef}, recurringRuleId: ${_this.recurringRuleId}, recurringDueOn: ${_this.recurringDueOn}, loanId: ${_this.loanId}, goalId: ${_this.goalId})';
}


}

/// @nodoc
abstract mixin class $TransactionEntryCopyWith<$Res>  {
  factory $TransactionEntryCopyWith(TransactionEntry value, $Res Function(TransactionEntry) _then) = _$TransactionEntryCopyWithImpl;
@useResult
$Res call({
 String id, TransactionKind kind, TransactionStatus status, DateTime occurredAt, String accountId, int amountMinor, String currencyCode, int fxRateE8, int baseAmountMinor, TransactionOrigin origin, String? toAccountId, int? toAmountMinor, String? toCurrencyCode, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, List<String> tags, String? externalRef, String? recurringRuleId, String? recurringDueOn, String? loanId, String? goalId
});




}
/// @nodoc
class _$TransactionEntryCopyWithImpl<$Res>
    implements $TransactionEntryCopyWith<$Res> {
  _$TransactionEntryCopyWithImpl(this._self, this._then);

  final TransactionEntry _self;
  final $Res Function(TransactionEntry) _then;

/// Create a copy of TransactionEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? status = null,Object? occurredAt = null,Object? accountId = null,Object? amountMinor = null,Object? currencyCode = null,Object? fxRateE8 = null,Object? baseAmountMinor = null,Object? origin = null,Object? toAccountId = freezed,Object? toAmountMinor = freezed,Object? toCurrencyCode = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? tags = null,Object? externalRef = freezed,Object? recurringRuleId = freezed,Object? recurringDueOn = freezed,Object? loanId = freezed,Object? goalId = freezed,}) {
  return _then(TransactionEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,fxRateE8: null == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int,baseAmountMinor: null == baseAmountMinor ? _self.baseAmountMinor : baseAmountMinor // ignore: cast_nullable_to_non_nullable
as int,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as TransactionOrigin,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,toCurrencyCode: freezed == toCurrencyCode ? _self.toCurrencyCode : toCurrencyCode // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,externalRef: freezed == externalRef ? _self.externalRef : externalRef // ignore: cast_nullable_to_non_nullable
as String?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,recurringDueOn: freezed == recurringDueOn ? _self.recurringDueOn : recurringDueOn // ignore: cast_nullable_to_non_nullable
as String?,loanId: freezed == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String?,goalId: freezed == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionEntry].
extension TransactionEntryPatterns on TransactionEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionEntry value)  $default,){
final _that = this;
switch (_that) {
case _TransactionEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionEntry value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TransactionKind kind,  TransactionStatus status,  DateTime occurredAt,  String accountId,  int amountMinor,  String currencyCode,  int fxRateE8,  int baseAmountMinor,  TransactionOrigin origin,  String? toAccountId,  int? toAmountMinor,  String? toCurrencyCode,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId,  String? goalId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionEntry() when $default != null:
return $default(_that.id,_that.kind,_that.status,_that.occurredAt,_that.accountId,_that.amountMinor,_that.currencyCode,_that.fxRateE8,_that.baseAmountMinor,_that.origin,_that.toAccountId,_that.toAmountMinor,_that.toCurrencyCode,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId,_that.goalId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TransactionKind kind,  TransactionStatus status,  DateTime occurredAt,  String accountId,  int amountMinor,  String currencyCode,  int fxRateE8,  int baseAmountMinor,  TransactionOrigin origin,  String? toAccountId,  int? toAmountMinor,  String? toCurrencyCode,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId,  String? goalId)  $default,) {final _that = this;
switch (_that) {
case _TransactionEntry():
return $default(_that.id,_that.kind,_that.status,_that.occurredAt,_that.accountId,_that.amountMinor,_that.currencyCode,_that.fxRateE8,_that.baseAmountMinor,_that.origin,_that.toAccountId,_that.toAmountMinor,_that.toCurrencyCode,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId,_that.goalId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TransactionKind kind,  TransactionStatus status,  DateTime occurredAt,  String accountId,  int amountMinor,  String currencyCode,  int fxRateE8,  int baseAmountMinor,  TransactionOrigin origin,  String? toAccountId,  int? toAmountMinor,  String? toCurrencyCode,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId,  String? goalId)?  $default,) {final _that = this;
switch (_that) {
case _TransactionEntry() when $default != null:
return $default(_that.id,_that.kind,_that.status,_that.occurredAt,_that.accountId,_that.amountMinor,_that.currencyCode,_that.fxRateE8,_that.baseAmountMinor,_that.origin,_that.toAccountId,_that.toAmountMinor,_that.toCurrencyCode,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId,_that.goalId);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionEntry implements TransactionEntry {
  const _TransactionEntry({required this.id, required this.kind, required this.status, required this.occurredAt, required this.accountId, required this.amountMinor, required this.currencyCode, required this.fxRateE8, required this.baseAmountMinor, required this.origin, this.toAccountId, this.toAmountMinor, this.toCurrencyCode, this.categoryId, this.incomeSourceId, this.counterpartyId, this.counterpartyName, this.paymentMethod, this.description = '', this.note,  List<String> tags = const <String>[], this.externalRef, this.recurringRuleId, this.recurringDueOn, this.loanId, this.goalId}): _tags = tags;
  

@override final  String id;
@override final  TransactionKind kind;
@override final  TransactionStatus status;
@override final  DateTime occurredAt;
@override final  String accountId;
@override final  int amountMinor;
@override final  String currencyCode;
@override final  int fxRateE8;
@override final  int baseAmountMinor;
@override final  TransactionOrigin origin;
@override final  String? toAccountId;
@override final  int? toAmountMinor;
@override final  String? toCurrencyCode;
@override final  String? categoryId;
@override final  String? incomeSourceId;
@override final  String? counterpartyId;
@override final  String? counterpartyName;
@override final  PaymentMethod? paymentMethod;
@override@JsonKey() final  String description;
@override final  String? note;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

@override final  String? externalRef;
@override final  String? recurringRuleId;
/// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
@override final  String? recurringDueOn;
@override final  String? loanId;
/// Goal of the live contribution backed by this transfer, if any. Such a
/// transfer is edited from the goal, not from the transactions list.
@override final  String? goalId;

/// Create a copy of TransactionEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionEntryCopyWith<_TransactionEntry> get copyWith => __$TransactionEntryCopyWithImpl<_TransactionEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.status, status) || other.status == status)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.fxRateE8, fxRateE8) || other.fxRateE8 == fxRateE8)&&(identical(other.baseAmountMinor, baseAmountMinor) || other.baseAmountMinor == baseAmountMinor)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.toAmountMinor, toAmountMinor) || other.toAmountMinor == toAmountMinor)&&(identical(other.toCurrencyCode, toCurrencyCode) || other.toCurrencyCode == toCurrencyCode)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.incomeSourceId, incomeSourceId) || other.incomeSourceId == incomeSourceId)&&(identical(other.counterpartyId, counterpartyId) || other.counterpartyId == counterpartyId)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&(identical(other.description, description) || other.description == description)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.externalRef, externalRef) || other.externalRef == externalRef)&&(identical(other.recurringRuleId, recurringRuleId) || other.recurringRuleId == recurringRuleId)&&(identical(other.recurringDueOn, recurringDueOn) || other.recurringDueOn == recurringDueOn)&&(identical(other.loanId, loanId) || other.loanId == loanId)&&(identical(other.goalId, goalId) || other.goalId == goalId));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,kind,status,occurredAt,accountId,amountMinor,currencyCode,fxRateE8,baseAmountMinor,origin,toAccountId,toAmountMinor,toCurrencyCode,categoryId,incomeSourceId,counterpartyId,counterpartyName,paymentMethod,description,note,const DeepCollectionEquality().hash(_tags),externalRef,recurringRuleId,recurringDueOn,loanId,goalId]);
}

@override
String toString() {
    return 'TransactionEntry(id: $id, kind: $kind, status: $status, occurredAt: $occurredAt, accountId: $accountId, amountMinor: $amountMinor, currencyCode: $currencyCode, fxRateE8: $fxRateE8, baseAmountMinor: $baseAmountMinor, origin: $origin, toAccountId: $toAccountId, toAmountMinor: $toAmountMinor, toCurrencyCode: $toCurrencyCode, categoryId: $categoryId, incomeSourceId: $incomeSourceId, counterpartyId: $counterpartyId, counterpartyName: $counterpartyName, paymentMethod: $paymentMethod, description: $description, note: $note, tags: $tags, externalRef: $externalRef, recurringRuleId: $recurringRuleId, recurringDueOn: $recurringDueOn, loanId: $loanId, goalId: $goalId)';
}


}

/// @nodoc
abstract mixin class _$TransactionEntryCopyWith<$Res> implements $TransactionEntryCopyWith<$Res> {
  factory _$TransactionEntryCopyWith(_TransactionEntry value, $Res Function(_TransactionEntry) _then) = __$TransactionEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, TransactionKind kind, TransactionStatus status, DateTime occurredAt, String accountId, int amountMinor, String currencyCode, int fxRateE8, int baseAmountMinor, TransactionOrigin origin, String? toAccountId, int? toAmountMinor, String? toCurrencyCode, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, List<String> tags, String? externalRef, String? recurringRuleId, String? recurringDueOn, String? loanId, String? goalId
});




}
/// @nodoc
class __$TransactionEntryCopyWithImpl<$Res>
    implements _$TransactionEntryCopyWith<$Res> {
  __$TransactionEntryCopyWithImpl(this._self, this._then);

  final _TransactionEntry _self;
  final $Res Function(_TransactionEntry) _then;

/// Create a copy of TransactionEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? status = null,Object? occurredAt = null,Object? accountId = null,Object? amountMinor = null,Object? currencyCode = null,Object? fxRateE8 = null,Object? baseAmountMinor = null,Object? origin = null,Object? toAccountId = freezed,Object? toAmountMinor = freezed,Object? toCurrencyCode = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? tags = null,Object? externalRef = freezed,Object? recurringRuleId = freezed,Object? recurringDueOn = freezed,Object? loanId = freezed,Object? goalId = freezed,}) {
  return _then(_TransactionEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,fxRateE8: null == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int,baseAmountMinor: null == baseAmountMinor ? _self.baseAmountMinor : baseAmountMinor // ignore: cast_nullable_to_non_nullable
as int,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as TransactionOrigin,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,toCurrencyCode: freezed == toCurrencyCode ? _self.toCurrencyCode : toCurrencyCode // ignore: cast_nullable_to_non_nullable
as String?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,externalRef: freezed == externalRef ? _self.externalRef : externalRef // ignore: cast_nullable_to_non_nullable
as String?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,recurringDueOn: freezed == recurringDueOn ? _self.recurringDueOn : recurringDueOn // ignore: cast_nullable_to_non_nullable
as String?,loanId: freezed == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String?,goalId: freezed == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$TransactionDraft {

/// Null when creating.
 String? get id; TransactionKind get kind; String get accountId; int get amountMinor; DateTime get occurredAt; TransactionStatus get status; String? get toAccountId;/// Required for transfers between different currencies.
 int? get toAmountMinor;/// Rate account currency → base currency (× 10^8). Required when the
/// account currency differs from the base currency.
 int? get fxRateE8; String? get categoryId; String? get incomeSourceId; String? get counterpartyName; PaymentMethod? get paymentMethod; String get description; String? get note; List<String> get tags; TransactionOrigin get origin;/// Stable key of the imported line, used to skip duplicates.
 String? get externalRef; String? get recurringRuleId;/// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
 String? get recurringDueOn; String? get loanId;
/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TransactionDraftCopyWith<TransactionDraft> get copyWith => _$TransactionDraftCopyWithImpl<TransactionDraft>(this as TransactionDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TransactionDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TransactionDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.occurredAt, _this.occurredAt) || other.occurredAt == _this.occurredAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.toAmountMinor, _this.toAmountMinor) || other.toAmountMinor == _this.toAmountMinor)&&(identical(other.fxRateE8, _this.fxRateE8) || other.fxRateE8 == _this.fxRateE8)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.incomeSourceId, _this.incomeSourceId) || other.incomeSourceId == _this.incomeSourceId)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.origin, _this.origin) || other.origin == _this.origin)&&(identical(other.externalRef, _this.externalRef) || other.externalRef == _this.externalRef)&&(identical(other.recurringRuleId, _this.recurringRuleId) || other.recurringRuleId == _this.recurringRuleId)&&(identical(other.recurringDueOn, _this.recurringDueOn) || other.recurringDueOn == _this.recurringDueOn)&&(identical(other.loanId, _this.loanId) || other.loanId == _this.loanId));
}


@override
int get hashCode {
  final _this = this as TransactionDraft;
  return Object.hashAll([runtimeType,_this.id,_this.kind,_this.accountId,_this.amountMinor,_this.occurredAt,_this.status,_this.toAccountId,_this.toAmountMinor,_this.fxRateE8,_this.categoryId,_this.incomeSourceId,_this.counterpartyName,_this.paymentMethod,_this.description,_this.note,const DeepCollectionEquality().hash(_this.tags),_this.origin,_this.externalRef,_this.recurringRuleId,_this.recurringDueOn,_this.loanId]);
}

@override
String toString() {
  final _this = this as TransactionDraft;
  return 'TransactionDraft(id: ${_this.id}, kind: ${_this.kind}, accountId: ${_this.accountId}, amountMinor: ${_this.amountMinor}, occurredAt: ${_this.occurredAt}, status: ${_this.status}, toAccountId: ${_this.toAccountId}, toAmountMinor: ${_this.toAmountMinor}, fxRateE8: ${_this.fxRateE8}, categoryId: ${_this.categoryId}, incomeSourceId: ${_this.incomeSourceId}, counterpartyName: ${_this.counterpartyName}, paymentMethod: ${_this.paymentMethod}, description: ${_this.description}, note: ${_this.note}, tags: ${_this.tags}, origin: ${_this.origin}, externalRef: ${_this.externalRef}, recurringRuleId: ${_this.recurringRuleId}, recurringDueOn: ${_this.recurringDueOn}, loanId: ${_this.loanId})';
}


}

/// @nodoc
abstract mixin class $TransactionDraftCopyWith<$Res>  {
  factory $TransactionDraftCopyWith(TransactionDraft value, $Res Function(TransactionDraft) _then) = _$TransactionDraftCopyWithImpl;
@useResult
$Res call({
 String? id, TransactionKind kind, String accountId, int amountMinor, DateTime occurredAt, TransactionStatus status, String? toAccountId, int? toAmountMinor, int? fxRateE8, String? categoryId, String? incomeSourceId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, List<String> tags, TransactionOrigin origin, String? externalRef, String? recurringRuleId, String? recurringDueOn, String? loanId
});




}
/// @nodoc
class _$TransactionDraftCopyWithImpl<$Res>
    implements $TransactionDraftCopyWith<$Res> {
  _$TransactionDraftCopyWithImpl(this._self, this._then);

  final TransactionDraft _self;
  final $Res Function(TransactionDraft) _then;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? kind = null,Object? accountId = null,Object? amountMinor = null,Object? occurredAt = null,Object? status = null,Object? toAccountId = freezed,Object? toAmountMinor = freezed,Object? fxRateE8 = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? tags = null,Object? origin = null,Object? externalRef = freezed,Object? recurringRuleId = freezed,Object? recurringDueOn = freezed,Object? loanId = freezed,}) {
  return _then(TransactionDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,fxRateE8: freezed == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as TransactionOrigin,externalRef: freezed == externalRef ? _self.externalRef : externalRef // ignore: cast_nullable_to_non_nullable
as String?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,recurringDueOn: freezed == recurringDueOn ? _self.recurringDueOn : recurringDueOn // ignore: cast_nullable_to_non_nullable
as String?,loanId: freezed == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TransactionDraft].
extension TransactionDraftPatterns on TransactionDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TransactionDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TransactionDraft value)  $default,){
final _that = this;
switch (_that) {
case _TransactionDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TransactionDraft value)?  $default,){
final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  TransactionKind kind,  String accountId,  int amountMinor,  DateTime occurredAt,  TransactionStatus status,  String? toAccountId,  int? toAmountMinor,  int? fxRateE8,  String? categoryId,  String? incomeSourceId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  TransactionOrigin origin,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
return $default(_that.id,_that.kind,_that.accountId,_that.amountMinor,_that.occurredAt,_that.status,_that.toAccountId,_that.toAmountMinor,_that.fxRateE8,_that.categoryId,_that.incomeSourceId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.origin,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  TransactionKind kind,  String accountId,  int amountMinor,  DateTime occurredAt,  TransactionStatus status,  String? toAccountId,  int? toAmountMinor,  int? fxRateE8,  String? categoryId,  String? incomeSourceId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  TransactionOrigin origin,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId)  $default,) {final _that = this;
switch (_that) {
case _TransactionDraft():
return $default(_that.id,_that.kind,_that.accountId,_that.amountMinor,_that.occurredAt,_that.status,_that.toAccountId,_that.toAmountMinor,_that.fxRateE8,_that.categoryId,_that.incomeSourceId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.origin,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  TransactionKind kind,  String accountId,  int amountMinor,  DateTime occurredAt,  TransactionStatus status,  String? toAccountId,  int? toAmountMinor,  int? fxRateE8,  String? categoryId,  String? incomeSourceId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  List<String> tags,  TransactionOrigin origin,  String? externalRef,  String? recurringRuleId,  String? recurringDueOn,  String? loanId)?  $default,) {final _that = this;
switch (_that) {
case _TransactionDraft() when $default != null:
return $default(_that.id,_that.kind,_that.accountId,_that.amountMinor,_that.occurredAt,_that.status,_that.toAccountId,_that.toAmountMinor,_that.fxRateE8,_that.categoryId,_that.incomeSourceId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.tags,_that.origin,_that.externalRef,_that.recurringRuleId,_that.recurringDueOn,_that.loanId);case _:
  return null;

}
}

}

/// @nodoc


class _TransactionDraft implements TransactionDraft {
  const _TransactionDraft({this.id, required this.kind, required this.accountId, required this.amountMinor, required this.occurredAt, this.status = TransactionStatus.cleared, this.toAccountId, this.toAmountMinor, this.fxRateE8, this.categoryId, this.incomeSourceId, this.counterpartyName, this.paymentMethod, this.description = '', this.note,  List<String> tags = const <String>[], this.origin = TransactionOrigin.manual, this.externalRef, this.recurringRuleId, this.recurringDueOn, this.loanId}): _tags = tags;
  

/// Null when creating.
@override final  String? id;
@override final  TransactionKind kind;
@override final  String accountId;
@override final  int amountMinor;
@override final  DateTime occurredAt;
@override@JsonKey() final  TransactionStatus status;
@override final  String? toAccountId;
/// Required for transfers between different currencies.
@override final  int? toAmountMinor;
/// Rate account currency → base currency (× 10^8). Required when the
/// account currency differs from the base currency.
@override final  int? fxRateE8;
@override final  String? categoryId;
@override final  String? incomeSourceId;
@override final  String? counterpartyName;
@override final  PaymentMethod? paymentMethod;
@override@JsonKey() final  String description;
@override final  String? note;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

@override@JsonKey() final  TransactionOrigin origin;
/// Stable key of the imported line, used to skip duplicates.
@override final  String? externalRef;
@override final  String? recurringRuleId;
/// Local date `YYYY-MM-DD` of the recurring occurrence this row fulfils.
@override final  String? recurringDueOn;
@override final  String? loanId;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TransactionDraftCopyWith<_TransactionDraft> get copyWith => __$TransactionDraftCopyWithImpl<_TransactionDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TransactionDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.occurredAt, occurredAt) || other.occurredAt == occurredAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.toAmountMinor, toAmountMinor) || other.toAmountMinor == toAmountMinor)&&(identical(other.fxRateE8, fxRateE8) || other.fxRateE8 == fxRateE8)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.incomeSourceId, incomeSourceId) || other.incomeSourceId == incomeSourceId)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&(identical(other.description, description) || other.description == description)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.externalRef, externalRef) || other.externalRef == externalRef)&&(identical(other.recurringRuleId, recurringRuleId) || other.recurringRuleId == recurringRuleId)&&(identical(other.recurringDueOn, recurringDueOn) || other.recurringDueOn == recurringDueOn)&&(identical(other.loanId, loanId) || other.loanId == loanId));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,kind,accountId,amountMinor,occurredAt,status,toAccountId,toAmountMinor,fxRateE8,categoryId,incomeSourceId,counterpartyName,paymentMethod,description,note,const DeepCollectionEquality().hash(_tags),origin,externalRef,recurringRuleId,recurringDueOn,loanId]);
}

@override
String toString() {
    return 'TransactionDraft(id: $id, kind: $kind, accountId: $accountId, amountMinor: $amountMinor, occurredAt: $occurredAt, status: $status, toAccountId: $toAccountId, toAmountMinor: $toAmountMinor, fxRateE8: $fxRateE8, categoryId: $categoryId, incomeSourceId: $incomeSourceId, counterpartyName: $counterpartyName, paymentMethod: $paymentMethod, description: $description, note: $note, tags: $tags, origin: $origin, externalRef: $externalRef, recurringRuleId: $recurringRuleId, recurringDueOn: $recurringDueOn, loanId: $loanId)';
}


}

/// @nodoc
abstract mixin class _$TransactionDraftCopyWith<$Res> implements $TransactionDraftCopyWith<$Res> {
  factory _$TransactionDraftCopyWith(_TransactionDraft value, $Res Function(_TransactionDraft) _then) = __$TransactionDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, TransactionKind kind, String accountId, int amountMinor, DateTime occurredAt, TransactionStatus status, String? toAccountId, int? toAmountMinor, int? fxRateE8, String? categoryId, String? incomeSourceId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, List<String> tags, TransactionOrigin origin, String? externalRef, String? recurringRuleId, String? recurringDueOn, String? loanId
});




}
/// @nodoc
class __$TransactionDraftCopyWithImpl<$Res>
    implements _$TransactionDraftCopyWith<$Res> {
  __$TransactionDraftCopyWithImpl(this._self, this._then);

  final _TransactionDraft _self;
  final $Res Function(_TransactionDraft) _then;

/// Create a copy of TransactionDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? kind = null,Object? accountId = null,Object? amountMinor = null,Object? occurredAt = null,Object? status = null,Object? toAccountId = freezed,Object? toAmountMinor = freezed,Object? fxRateE8 = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? tags = null,Object? origin = null,Object? externalRef = freezed,Object? recurringRuleId = freezed,Object? recurringDueOn = freezed,Object? loanId = freezed,}) {
  return _then(_TransactionDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,occurredAt: null == occurredAt ? _self.occurredAt : occurredAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TransactionStatus,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,fxRateE8: freezed == fxRateE8 ? _self.fxRateE8 : fxRateE8 // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as TransactionOrigin,externalRef: freezed == externalRef ? _self.externalRef : externalRef // ignore: cast_nullable_to_non_nullable
as String?,recurringRuleId: freezed == recurringRuleId ? _self.recurringRuleId : recurringRuleId // ignore: cast_nullable_to_non_nullable
as String?,recurringDueOn: freezed == recurringDueOn ? _self.recurringDueOn : recurringDueOn // ignore: cast_nullable_to_non_nullable
as String?,loanId: freezed == loanId ? _self.loanId : loanId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
