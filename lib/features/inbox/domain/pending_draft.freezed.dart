// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pending_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PendingDraft {

 AlertKind get kind; int get amountMinor; String get currencyCode;/// Local date `YYYY-MM-DD`.
 String get occurredOn;/// False when the alert had no date and today was used.
 bool get dateFromAlert; String? get accountId; String? get toAccountId; String? get last4; String get description; String? get bankName; int get confidenceBp; bool get possibleDuplicate;/// Category suggested from the history of that shop. It may be gone by
/// now: check it is still a live expense category before using it.
 String? get categoryId;
/// Create a copy of PendingDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingDraftCopyWith<PendingDraft> get copyWith => _$PendingDraftCopyWithImpl<PendingDraft>(this as PendingDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PendingDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingDraft&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.occurredOn, _this.occurredOn) || other.occurredOn == _this.occurredOn)&&(identical(other.dateFromAlert, _this.dateFromAlert) || other.dateFromAlert == _this.dateFromAlert)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.last4, _this.last4) || other.last4 == _this.last4)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.bankName, _this.bankName) || other.bankName == _this.bankName)&&(identical(other.confidenceBp, _this.confidenceBp) || other.confidenceBp == _this.confidenceBp)&&(identical(other.possibleDuplicate, _this.possibleDuplicate) || other.possibleDuplicate == _this.possibleDuplicate)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId));
}


@override
int get hashCode {
  final _this = this as PendingDraft;
  return Object.hash(runtimeType,_this.kind,_this.amountMinor,_this.currencyCode,_this.occurredOn,_this.dateFromAlert,_this.accountId,_this.toAccountId,_this.last4,_this.description,_this.bankName,_this.confidenceBp,_this.possibleDuplicate,_this.categoryId);
}

@override
String toString() {
  final _this = this as PendingDraft;
  return 'PendingDraft(kind: ${_this.kind}, amountMinor: ${_this.amountMinor}, currencyCode: ${_this.currencyCode}, occurredOn: ${_this.occurredOn}, dateFromAlert: ${_this.dateFromAlert}, accountId: ${_this.accountId}, toAccountId: ${_this.toAccountId}, last4: ${_this.last4}, description: ${_this.description}, bankName: ${_this.bankName}, confidenceBp: ${_this.confidenceBp}, possibleDuplicate: ${_this.possibleDuplicate}, categoryId: ${_this.categoryId})';
}


}

/// @nodoc
abstract mixin class $PendingDraftCopyWith<$Res>  {
  factory $PendingDraftCopyWith(PendingDraft value, $Res Function(PendingDraft) _then) = _$PendingDraftCopyWithImpl;
@useResult
$Res call({
 AlertKind kind, int amountMinor, String currencyCode, String occurredOn, bool dateFromAlert, String? accountId, String? toAccountId, String? last4, String description, String? bankName, int confidenceBp, bool possibleDuplicate, String? categoryId
});




}
/// @nodoc
class _$PendingDraftCopyWithImpl<$Res>
    implements $PendingDraftCopyWith<$Res> {
  _$PendingDraftCopyWithImpl(this._self, this._then);

  final PendingDraft _self;
  final $Res Function(PendingDraft) _then;

/// Create a copy of PendingDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? amountMinor = null,Object? currencyCode = null,Object? occurredOn = null,Object? dateFromAlert = null,Object? accountId = freezed,Object? toAccountId = freezed,Object? last4 = freezed,Object? description = null,Object? bankName = freezed,Object? confidenceBp = null,Object? possibleDuplicate = null,Object? categoryId = freezed,}) {
  return _then(PendingDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AlertKind,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,occurredOn: null == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String,dateFromAlert: null == dateFromAlert ? _self.dateFromAlert : dateFromAlert // ignore: cast_nullable_to_non_nullable
as bool,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,last4: freezed == last4 ? _self.last4 : last4 // ignore: cast_nullable_to_non_nullable
as String?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,confidenceBp: null == confidenceBp ? _self.confidenceBp : confidenceBp // ignore: cast_nullable_to_non_nullable
as int,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PendingDraft].
extension PendingDraftPatterns on PendingDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingDraft value)  $default,){
final _that = this;
switch (_that) {
case _PendingDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingDraft value)?  $default,){
final _that = this;
switch (_that) {
case _PendingDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AlertKind kind,  int amountMinor,  String currencyCode,  String occurredOn,  bool dateFromAlert,  String? accountId,  String? toAccountId,  String? last4,  String description,  String? bankName,  int confidenceBp,  bool possibleDuplicate,  String? categoryId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingDraft() when $default != null:
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.dateFromAlert,_that.accountId,_that.toAccountId,_that.last4,_that.description,_that.bankName,_that.confidenceBp,_that.possibleDuplicate,_that.categoryId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AlertKind kind,  int amountMinor,  String currencyCode,  String occurredOn,  bool dateFromAlert,  String? accountId,  String? toAccountId,  String? last4,  String description,  String? bankName,  int confidenceBp,  bool possibleDuplicate,  String? categoryId)  $default,) {final _that = this;
switch (_that) {
case _PendingDraft():
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.dateFromAlert,_that.accountId,_that.toAccountId,_that.last4,_that.description,_that.bankName,_that.confidenceBp,_that.possibleDuplicate,_that.categoryId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AlertKind kind,  int amountMinor,  String currencyCode,  String occurredOn,  bool dateFromAlert,  String? accountId,  String? toAccountId,  String? last4,  String description,  String? bankName,  int confidenceBp,  bool possibleDuplicate,  String? categoryId)?  $default,) {final _that = this;
switch (_that) {
case _PendingDraft() when $default != null:
return $default(_that.kind,_that.amountMinor,_that.currencyCode,_that.occurredOn,_that.dateFromAlert,_that.accountId,_that.toAccountId,_that.last4,_that.description,_that.bankName,_that.confidenceBp,_that.possibleDuplicate,_that.categoryId);case _:
  return null;

}
}

}

/// @nodoc


class _PendingDraft implements PendingDraft {
  const _PendingDraft({required this.kind, required this.amountMinor, required this.currencyCode, required this.occurredOn, required this.dateFromAlert, this.accountId, this.toAccountId, this.last4, required this.description, this.bankName, required this.confidenceBp, required this.possibleDuplicate, this.categoryId});
  

@override final  AlertKind kind;
@override final  int amountMinor;
@override final  String currencyCode;
/// Local date `YYYY-MM-DD`.
@override final  String occurredOn;
/// False when the alert had no date and today was used.
@override final  bool dateFromAlert;
@override final  String? accountId;
@override final  String? toAccountId;
@override final  String? last4;
@override final  String description;
@override final  String? bankName;
@override final  int confidenceBp;
@override final  bool possibleDuplicate;
/// Category suggested from the history of that shop. It may be gone by
/// now: check it is still a live expense category before using it.
@override final  String? categoryId;

/// Create a copy of PendingDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingDraftCopyWith<_PendingDraft> get copyWith => __$PendingDraftCopyWithImpl<_PendingDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingDraft&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.occurredOn, occurredOn) || other.occurredOn == occurredOn)&&(identical(other.dateFromAlert, dateFromAlert) || other.dateFromAlert == dateFromAlert)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.last4, last4) || other.last4 == last4)&&(identical(other.description, description) || other.description == description)&&(identical(other.bankName, bankName) || other.bankName == bankName)&&(identical(other.confidenceBp, confidenceBp) || other.confidenceBp == confidenceBp)&&(identical(other.possibleDuplicate, possibleDuplicate) || other.possibleDuplicate == possibleDuplicate)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,amountMinor,currencyCode,occurredOn,dateFromAlert,accountId,toAccountId,last4,description,bankName,confidenceBp,possibleDuplicate,categoryId);
}

@override
String toString() {
    return 'PendingDraft(kind: $kind, amountMinor: $amountMinor, currencyCode: $currencyCode, occurredOn: $occurredOn, dateFromAlert: $dateFromAlert, accountId: $accountId, toAccountId: $toAccountId, last4: $last4, description: $description, bankName: $bankName, confidenceBp: $confidenceBp, possibleDuplicate: $possibleDuplicate, categoryId: $categoryId)';
}


}

/// @nodoc
abstract mixin class _$PendingDraftCopyWith<$Res> implements $PendingDraftCopyWith<$Res> {
  factory _$PendingDraftCopyWith(_PendingDraft value, $Res Function(_PendingDraft) _then) = __$PendingDraftCopyWithImpl;
@override @useResult
$Res call({
 AlertKind kind, int amountMinor, String currencyCode, String occurredOn, bool dateFromAlert, String? accountId, String? toAccountId, String? last4, String description, String? bankName, int confidenceBp, bool possibleDuplicate, String? categoryId
});




}
/// @nodoc
class __$PendingDraftCopyWithImpl<$Res>
    implements _$PendingDraftCopyWith<$Res> {
  __$PendingDraftCopyWithImpl(this._self, this._then);

  final _PendingDraft _self;
  final $Res Function(_PendingDraft) _then;

/// Create a copy of PendingDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? amountMinor = null,Object? currencyCode = null,Object? occurredOn = null,Object? dateFromAlert = null,Object? accountId = freezed,Object? toAccountId = freezed,Object? last4 = freezed,Object? description = null,Object? bankName = freezed,Object? confidenceBp = null,Object? possibleDuplicate = null,Object? categoryId = freezed,}) {
  return _then(_PendingDraft(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AlertKind,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,occurredOn: null == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String,dateFromAlert: null == dateFromAlert ? _self.dateFromAlert : dateFromAlert // ignore: cast_nullable_to_non_nullable
as bool,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,last4: freezed == last4 ? _self.last4 : last4 // ignore: cast_nullable_to_non_nullable
as String?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,bankName: freezed == bankName ? _self.bankName : bankName // ignore: cast_nullable_to_non_nullable
as String?,confidenceBp: null == confidenceBp ? _self.confidenceBp : confidenceBp // ignore: cast_nullable_to_non_nullable
as int,possibleDuplicate: null == possibleDuplicate ? _self.possibleDuplicate : possibleDuplicate // ignore: cast_nullable_to_non_nullable
as bool,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
