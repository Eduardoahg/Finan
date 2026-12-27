// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recurring_rule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecurringSchedule {

 RecurrenceFrequency get frequency; int get interval; int? get byMonthDay; String get startOn; String? get endOn; int? get maxOccurrences;
/// Create a copy of RecurringSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringScheduleCopyWith<RecurringSchedule> get copyWith => _$RecurringScheduleCopyWithImpl<RecurringSchedule>(this as RecurringSchedule, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecurringSchedule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringSchedule&&(identical(other.frequency, _this.frequency) || other.frequency == _this.frequency)&&(identical(other.interval, _this.interval) || other.interval == _this.interval)&&(identical(other.byMonthDay, _this.byMonthDay) || other.byMonthDay == _this.byMonthDay)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.endOn, _this.endOn) || other.endOn == _this.endOn)&&(identical(other.maxOccurrences, _this.maxOccurrences) || other.maxOccurrences == _this.maxOccurrences));
}


@override
int get hashCode {
  final _this = this as RecurringSchedule;
  return Object.hash(runtimeType,_this.frequency,_this.interval,_this.byMonthDay,_this.startOn,_this.endOn,_this.maxOccurrences);
}

@override
String toString() {
  final _this = this as RecurringSchedule;
  return 'RecurringSchedule(frequency: ${_this.frequency}, interval: ${_this.interval}, byMonthDay: ${_this.byMonthDay}, startOn: ${_this.startOn}, endOn: ${_this.endOn}, maxOccurrences: ${_this.maxOccurrences})';
}


}

/// @nodoc
abstract mixin class $RecurringScheduleCopyWith<$Res>  {
  factory $RecurringScheduleCopyWith(RecurringSchedule value, $Res Function(RecurringSchedule) _then) = _$RecurringScheduleCopyWithImpl;
@useResult
$Res call({
 RecurrenceFrequency frequency, int interval, int? byMonthDay, String startOn, String? endOn, int? maxOccurrences
});




}
/// @nodoc
class _$RecurringScheduleCopyWithImpl<$Res>
    implements $RecurringScheduleCopyWith<$Res> {
  _$RecurringScheduleCopyWithImpl(this._self, this._then);

  final RecurringSchedule _self;
  final $Res Function(RecurringSchedule) _then;

/// Create a copy of RecurringSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? frequency = null,Object? interval = null,Object? byMonthDay = freezed,Object? startOn = null,Object? endOn = freezed,Object? maxOccurrences = freezed,}) {
  return _then(RecurringSchedule(
frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as RecurrenceFrequency,interval: null == interval ? _self.interval : interval // ignore: cast_nullable_to_non_nullable
as int,byMonthDay: freezed == byMonthDay ? _self.byMonthDay : byMonthDay // ignore: cast_nullable_to_non_nullable
as int?,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,endOn: freezed == endOn ? _self.endOn : endOn // ignore: cast_nullable_to_non_nullable
as String?,maxOccurrences: freezed == maxOccurrences ? _self.maxOccurrences : maxOccurrences // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [RecurringSchedule].
extension RecurringSchedulePatterns on RecurringSchedule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringSchedule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringSchedule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringSchedule value)  $default,){
final _that = this;
switch (_that) {
case _RecurringSchedule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringSchedule value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringSchedule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( RecurrenceFrequency frequency,  int interval,  int? byMonthDay,  String startOn,  String? endOn,  int? maxOccurrences)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringSchedule() when $default != null:
return $default(_that.frequency,_that.interval,_that.byMonthDay,_that.startOn,_that.endOn,_that.maxOccurrences);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( RecurrenceFrequency frequency,  int interval,  int? byMonthDay,  String startOn,  String? endOn,  int? maxOccurrences)  $default,) {final _that = this;
switch (_that) {
case _RecurringSchedule():
return $default(_that.frequency,_that.interval,_that.byMonthDay,_that.startOn,_that.endOn,_that.maxOccurrences);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( RecurrenceFrequency frequency,  int interval,  int? byMonthDay,  String startOn,  String? endOn,  int? maxOccurrences)?  $default,) {final _that = this;
switch (_that) {
case _RecurringSchedule() when $default != null:
return $default(_that.frequency,_that.interval,_that.byMonthDay,_that.startOn,_that.endOn,_that.maxOccurrences);case _:
  return null;

}
}

}

/// @nodoc


class _RecurringSchedule implements RecurringSchedule {
  const _RecurringSchedule({required this.frequency, this.interval = 1, this.byMonthDay, required this.startOn, this.endOn, this.maxOccurrences});
  

@override final  RecurrenceFrequency frequency;
@override@JsonKey() final  int interval;
@override final  int? byMonthDay;
@override final  String startOn;
@override final  String? endOn;
@override final  int? maxOccurrences;

/// Create a copy of RecurringSchedule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringScheduleCopyWith<_RecurringSchedule> get copyWith => __$RecurringScheduleCopyWithImpl<_RecurringSchedule>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringSchedule&&(identical(other.frequency, frequency) || other.frequency == frequency)&&(identical(other.interval, interval) || other.interval == interval)&&(identical(other.byMonthDay, byMonthDay) || other.byMonthDay == byMonthDay)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.endOn, endOn) || other.endOn == endOn)&&(identical(other.maxOccurrences, maxOccurrences) || other.maxOccurrences == maxOccurrences));
}


@override
int get hashCode {
    return Object.hash(runtimeType,frequency,interval,byMonthDay,startOn,endOn,maxOccurrences);
}

@override
String toString() {
    return 'RecurringSchedule(frequency: $frequency, interval: $interval, byMonthDay: $byMonthDay, startOn: $startOn, endOn: $endOn, maxOccurrences: $maxOccurrences)';
}


}

/// @nodoc
abstract mixin class _$RecurringScheduleCopyWith<$Res> implements $RecurringScheduleCopyWith<$Res> {
  factory _$RecurringScheduleCopyWith(_RecurringSchedule value, $Res Function(_RecurringSchedule) _then) = __$RecurringScheduleCopyWithImpl;
@override @useResult
$Res call({
 RecurrenceFrequency frequency, int interval, int? byMonthDay, String startOn, String? endOn, int? maxOccurrences
});




}
/// @nodoc
class __$RecurringScheduleCopyWithImpl<$Res>
    implements _$RecurringScheduleCopyWith<$Res> {
  __$RecurringScheduleCopyWithImpl(this._self, this._then);

  final _RecurringSchedule _self;
  final $Res Function(_RecurringSchedule) _then;

/// Create a copy of RecurringSchedule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? frequency = null,Object? interval = null,Object? byMonthDay = freezed,Object? startOn = null,Object? endOn = freezed,Object? maxOccurrences = freezed,}) {
  return _then(_RecurringSchedule(
frequency: null == frequency ? _self.frequency : frequency // ignore: cast_nullable_to_non_nullable
as RecurrenceFrequency,interval: null == interval ? _self.interval : interval // ignore: cast_nullable_to_non_nullable
as int,byMonthDay: freezed == byMonthDay ? _self.byMonthDay : byMonthDay // ignore: cast_nullable_to_non_nullable
as int?,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,endOn: freezed == endOn ? _self.endOn : endOn // ignore: cast_nullable_to_non_nullable
as String?,maxOccurrences: freezed == maxOccurrences ? _self.maxOccurrences : maxOccurrences // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$RecurringRule {

 String get id; String get name; TransactionKind get kind; String get accountId; String? get toAccountId; int get amountMinor; String get currencyCode; int? get toAmountMinor; String? get categoryId; String? get incomeSourceId; String? get counterpartyId; String? get counterpartyName; PaymentMethod? get paymentMethod; String get description; String? get note; RecurringSchedule get schedule; int get occurrenceCount; String? get nextDueOn; RecurringMode get mode; RecurringStatus get status;/// Time of the due-date notice, in minutes since local midnight; null
/// means the default time.
 int? get noticeMinute;
/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringRuleCopyWith<RecurringRule> get copyWith => _$RecurringRuleCopyWithImpl<RecurringRule>(this as RecurringRule, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecurringRule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringRule&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.toAmountMinor, _this.toAmountMinor) || other.toAmountMinor == _this.toAmountMinor)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.incomeSourceId, _this.incomeSourceId) || other.incomeSourceId == _this.incomeSourceId)&&(identical(other.counterpartyId, _this.counterpartyId) || other.counterpartyId == _this.counterpartyId)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.schedule, _this.schedule) || other.schedule == _this.schedule)&&(identical(other.occurrenceCount, _this.occurrenceCount) || other.occurrenceCount == _this.occurrenceCount)&&(identical(other.nextDueOn, _this.nextDueOn) || other.nextDueOn == _this.nextDueOn)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.noticeMinute, _this.noticeMinute) || other.noticeMinute == _this.noticeMinute));
}


@override
int get hashCode {
  final _this = this as RecurringRule;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.kind,_this.accountId,_this.toAccountId,_this.amountMinor,_this.currencyCode,_this.toAmountMinor,_this.categoryId,_this.incomeSourceId,_this.counterpartyId,_this.counterpartyName,_this.paymentMethod,_this.description,_this.note,_this.schedule,_this.occurrenceCount,_this.nextDueOn,_this.mode,_this.status,_this.noticeMinute]);
}

@override
String toString() {
  final _this = this as RecurringRule;
  return 'RecurringRule(id: ${_this.id}, name: ${_this.name}, kind: ${_this.kind}, accountId: ${_this.accountId}, toAccountId: ${_this.toAccountId}, amountMinor: ${_this.amountMinor}, currencyCode: ${_this.currencyCode}, toAmountMinor: ${_this.toAmountMinor}, categoryId: ${_this.categoryId}, incomeSourceId: ${_this.incomeSourceId}, counterpartyId: ${_this.counterpartyId}, counterpartyName: ${_this.counterpartyName}, paymentMethod: ${_this.paymentMethod}, description: ${_this.description}, note: ${_this.note}, schedule: ${_this.schedule}, occurrenceCount: ${_this.occurrenceCount}, nextDueOn: ${_this.nextDueOn}, mode: ${_this.mode}, status: ${_this.status}, noticeMinute: ${_this.noticeMinute})';
}


}

/// @nodoc
abstract mixin class $RecurringRuleCopyWith<$Res>  {
  factory $RecurringRuleCopyWith(RecurringRule value, $Res Function(RecurringRule) _then) = _$RecurringRuleCopyWithImpl;
@useResult
$Res call({
 String id, String name, TransactionKind kind, String accountId, String? toAccountId, int amountMinor, String currencyCode, int? toAmountMinor, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, RecurringSchedule schedule, int occurrenceCount, String? nextDueOn, RecurringMode mode, RecurringStatus status, int? noticeMinute
});


$RecurringScheduleCopyWith<$Res> get schedule;

}
/// @nodoc
class _$RecurringRuleCopyWithImpl<$Res>
    implements $RecurringRuleCopyWith<$Res> {
  _$RecurringRuleCopyWithImpl(this._self, this._then);

  final RecurringRule _self;
  final $Res Function(RecurringRule) _then;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? accountId = null,Object? toAccountId = freezed,Object? amountMinor = null,Object? currencyCode = null,Object? toAmountMinor = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? schedule = null,Object? occurrenceCount = null,Object? nextDueOn = freezed,Object? mode = null,Object? status = null,Object? noticeMinute = freezed,}) {
  return _then(RecurringRule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as RecurringSchedule,occurrenceCount: null == occurrenceCount ? _self.occurrenceCount : occurrenceCount // ignore: cast_nullable_to_non_nullable
as int,nextDueOn: freezed == nextDueOn ? _self.nextDueOn : nextDueOn // ignore: cast_nullable_to_non_nullable
as String?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as RecurringMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecurringStatus,noticeMinute: freezed == noticeMinute ? _self.noticeMinute : noticeMinute // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecurringScheduleCopyWith<$Res> get schedule {
  
  return $RecurringScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}
}


/// Adds pattern-matching-related methods to [RecurringRule].
extension RecurringRulePatterns on RecurringRule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringRule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringRule value)  $default,){
final _that = this;
switch (_that) {
case _RecurringRule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringRule value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  String currencyCode,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  int occurrenceCount,  String? nextDueOn,  RecurringMode mode,  RecurringStatus status,  int? noticeMinute)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.currencyCode,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.occurrenceCount,_that.nextDueOn,_that.mode,_that.status,_that.noticeMinute);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  String currencyCode,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  int occurrenceCount,  String? nextDueOn,  RecurringMode mode,  RecurringStatus status,  int? noticeMinute)  $default,) {final _that = this;
switch (_that) {
case _RecurringRule():
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.currencyCode,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.occurrenceCount,_that.nextDueOn,_that.mode,_that.status,_that.noticeMinute);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  String currencyCode,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  int occurrenceCount,  String? nextDueOn,  RecurringMode mode,  RecurringStatus status,  int? noticeMinute)?  $default,) {final _that = this;
switch (_that) {
case _RecurringRule() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.currencyCode,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.occurrenceCount,_that.nextDueOn,_that.mode,_that.status,_that.noticeMinute);case _:
  return null;

}
}

}

/// @nodoc


class _RecurringRule implements RecurringRule {
  const _RecurringRule({required this.id, required this.name, required this.kind, required this.accountId, this.toAccountId, required this.amountMinor, required this.currencyCode, this.toAmountMinor, this.categoryId, this.incomeSourceId, this.counterpartyId, this.counterpartyName, this.paymentMethod, this.description = '', this.note, required this.schedule, required this.occurrenceCount, this.nextDueOn, required this.mode, required this.status, this.noticeMinute});
  

@override final  String id;
@override final  String name;
@override final  TransactionKind kind;
@override final  String accountId;
@override final  String? toAccountId;
@override final  int amountMinor;
@override final  String currencyCode;
@override final  int? toAmountMinor;
@override final  String? categoryId;
@override final  String? incomeSourceId;
@override final  String? counterpartyId;
@override final  String? counterpartyName;
@override final  PaymentMethod? paymentMethod;
@override@JsonKey() final  String description;
@override final  String? note;
@override final  RecurringSchedule schedule;
@override final  int occurrenceCount;
@override final  String? nextDueOn;
@override final  RecurringMode mode;
@override final  RecurringStatus status;
/// Time of the due-date notice, in minutes since local midnight; null
/// means the default time.
@override final  int? noticeMinute;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringRuleCopyWith<_RecurringRule> get copyWith => __$RecurringRuleCopyWithImpl<_RecurringRule>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringRule&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.toAmountMinor, toAmountMinor) || other.toAmountMinor == toAmountMinor)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.incomeSourceId, incomeSourceId) || other.incomeSourceId == incomeSourceId)&&(identical(other.counterpartyId, counterpartyId) || other.counterpartyId == counterpartyId)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&(identical(other.description, description) || other.description == description)&&(identical(other.note, note) || other.note == note)&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.occurrenceCount, occurrenceCount) || other.occurrenceCount == occurrenceCount)&&(identical(other.nextDueOn, nextDueOn) || other.nextDueOn == nextDueOn)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.status, status) || other.status == status)&&(identical(other.noticeMinute, noticeMinute) || other.noticeMinute == noticeMinute));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,name,kind,accountId,toAccountId,amountMinor,currencyCode,toAmountMinor,categoryId,incomeSourceId,counterpartyId,counterpartyName,paymentMethod,description,note,schedule,occurrenceCount,nextDueOn,mode,status,noticeMinute]);
}

@override
String toString() {
    return 'RecurringRule(id: $id, name: $name, kind: $kind, accountId: $accountId, toAccountId: $toAccountId, amountMinor: $amountMinor, currencyCode: $currencyCode, toAmountMinor: $toAmountMinor, categoryId: $categoryId, incomeSourceId: $incomeSourceId, counterpartyId: $counterpartyId, counterpartyName: $counterpartyName, paymentMethod: $paymentMethod, description: $description, note: $note, schedule: $schedule, occurrenceCount: $occurrenceCount, nextDueOn: $nextDueOn, mode: $mode, status: $status, noticeMinute: $noticeMinute)';
}


}

/// @nodoc
abstract mixin class _$RecurringRuleCopyWith<$Res> implements $RecurringRuleCopyWith<$Res> {
  factory _$RecurringRuleCopyWith(_RecurringRule value, $Res Function(_RecurringRule) _then) = __$RecurringRuleCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, TransactionKind kind, String accountId, String? toAccountId, int amountMinor, String currencyCode, int? toAmountMinor, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, RecurringSchedule schedule, int occurrenceCount, String? nextDueOn, RecurringMode mode, RecurringStatus status, int? noticeMinute
});


@override $RecurringScheduleCopyWith<$Res> get schedule;

}
/// @nodoc
class __$RecurringRuleCopyWithImpl<$Res>
    implements _$RecurringRuleCopyWith<$Res> {
  __$RecurringRuleCopyWithImpl(this._self, this._then);

  final _RecurringRule _self;
  final $Res Function(_RecurringRule) _then;

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kind = null,Object? accountId = null,Object? toAccountId = freezed,Object? amountMinor = null,Object? currencyCode = null,Object? toAmountMinor = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? schedule = null,Object? occurrenceCount = null,Object? nextDueOn = freezed,Object? mode = null,Object? status = null,Object? noticeMinute = freezed,}) {
  return _then(_RecurringRule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as RecurringSchedule,occurrenceCount: null == occurrenceCount ? _self.occurrenceCount : occurrenceCount // ignore: cast_nullable_to_non_nullable
as int,nextDueOn: freezed == nextDueOn ? _self.nextDueOn : nextDueOn // ignore: cast_nullable_to_non_nullable
as String?,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as RecurringMode,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecurringStatus,noticeMinute: freezed == noticeMinute ? _self.noticeMinute : noticeMinute // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of RecurringRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecurringScheduleCopyWith<$Res> get schedule {
  
  return $RecurringScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}
}

/// @nodoc
mixin _$RecurringRuleDraft {

 String? get id; String get name; TransactionKind get kind; String get accountId; String? get toAccountId; int get amountMinor; int? get toAmountMinor; String? get categoryId; String? get incomeSourceId; String? get counterpartyId; String? get counterpartyName; PaymentMethod? get paymentMethod; String get description; String? get note; RecurringSchedule get schedule; RecurringMode get mode; int? get noticeMinute;
/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecurringRuleDraftCopyWith<RecurringRuleDraft> get copyWith => _$RecurringRuleDraftCopyWithImpl<RecurringRuleDraft>(this as RecurringRuleDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecurringRuleDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecurringRuleDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.toAccountId, _this.toAccountId) || other.toAccountId == _this.toAccountId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.toAmountMinor, _this.toAmountMinor) || other.toAmountMinor == _this.toAmountMinor)&&(identical(other.categoryId, _this.categoryId) || other.categoryId == _this.categoryId)&&(identical(other.incomeSourceId, _this.incomeSourceId) || other.incomeSourceId == _this.incomeSourceId)&&(identical(other.counterpartyId, _this.counterpartyId) || other.counterpartyId == _this.counterpartyId)&&(identical(other.counterpartyName, _this.counterpartyName) || other.counterpartyName == _this.counterpartyName)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.schedule, _this.schedule) || other.schedule == _this.schedule)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.noticeMinute, _this.noticeMinute) || other.noticeMinute == _this.noticeMinute));
}


@override
int get hashCode {
  final _this = this as RecurringRuleDraft;
  return Object.hash(runtimeType,_this.id,_this.name,_this.kind,_this.accountId,_this.toAccountId,_this.amountMinor,_this.toAmountMinor,_this.categoryId,_this.incomeSourceId,_this.counterpartyId,_this.counterpartyName,_this.paymentMethod,_this.description,_this.note,_this.schedule,_this.mode,_this.noticeMinute);
}

@override
String toString() {
  final _this = this as RecurringRuleDraft;
  return 'RecurringRuleDraft(id: ${_this.id}, name: ${_this.name}, kind: ${_this.kind}, accountId: ${_this.accountId}, toAccountId: ${_this.toAccountId}, amountMinor: ${_this.amountMinor}, toAmountMinor: ${_this.toAmountMinor}, categoryId: ${_this.categoryId}, incomeSourceId: ${_this.incomeSourceId}, counterpartyId: ${_this.counterpartyId}, counterpartyName: ${_this.counterpartyName}, paymentMethod: ${_this.paymentMethod}, description: ${_this.description}, note: ${_this.note}, schedule: ${_this.schedule}, mode: ${_this.mode}, noticeMinute: ${_this.noticeMinute})';
}


}

/// @nodoc
abstract mixin class $RecurringRuleDraftCopyWith<$Res>  {
  factory $RecurringRuleDraftCopyWith(RecurringRuleDraft value, $Res Function(RecurringRuleDraft) _then) = _$RecurringRuleDraftCopyWithImpl;
@useResult
$Res call({
 String? id, String name, TransactionKind kind, String accountId, String? toAccountId, int amountMinor, int? toAmountMinor, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, RecurringSchedule schedule, RecurringMode mode, int? noticeMinute
});


$RecurringScheduleCopyWith<$Res> get schedule;

}
/// @nodoc
class _$RecurringRuleDraftCopyWithImpl<$Res>
    implements $RecurringRuleDraftCopyWith<$Res> {
  _$RecurringRuleDraftCopyWithImpl(this._self, this._then);

  final RecurringRuleDraft _self;
  final $Res Function(RecurringRuleDraft) _then;

/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? kind = null,Object? accountId = null,Object? toAccountId = freezed,Object? amountMinor = null,Object? toAmountMinor = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? schedule = null,Object? mode = null,Object? noticeMinute = freezed,}) {
  return _then(RecurringRuleDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as RecurringSchedule,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as RecurringMode,noticeMinute: freezed == noticeMinute ? _self.noticeMinute : noticeMinute // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecurringScheduleCopyWith<$Res> get schedule {
  
  return $RecurringScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}
}


/// Adds pattern-matching-related methods to [RecurringRuleDraft].
extension RecurringRuleDraftPatterns on RecurringRuleDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecurringRuleDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecurringRuleDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecurringRuleDraft value)  $default,){
final _that = this;
switch (_that) {
case _RecurringRuleDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecurringRuleDraft value)?  $default,){
final _that = this;
switch (_that) {
case _RecurringRuleDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  RecurringMode mode,  int? noticeMinute)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecurringRuleDraft() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.mode,_that.noticeMinute);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  RecurringMode mode,  int? noticeMinute)  $default,) {final _that = this;
switch (_that) {
case _RecurringRuleDraft():
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.mode,_that.noticeMinute);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String name,  TransactionKind kind,  String accountId,  String? toAccountId,  int amountMinor,  int? toAmountMinor,  String? categoryId,  String? incomeSourceId,  String? counterpartyId,  String? counterpartyName,  PaymentMethod? paymentMethod,  String description,  String? note,  RecurringSchedule schedule,  RecurringMode mode,  int? noticeMinute)?  $default,) {final _that = this;
switch (_that) {
case _RecurringRuleDraft() when $default != null:
return $default(_that.id,_that.name,_that.kind,_that.accountId,_that.toAccountId,_that.amountMinor,_that.toAmountMinor,_that.categoryId,_that.incomeSourceId,_that.counterpartyId,_that.counterpartyName,_that.paymentMethod,_that.description,_that.note,_that.schedule,_that.mode,_that.noticeMinute);case _:
  return null;

}
}

}

/// @nodoc


class _RecurringRuleDraft implements RecurringRuleDraft {
  const _RecurringRuleDraft({this.id, required this.name, required this.kind, required this.accountId, this.toAccountId, required this.amountMinor, this.toAmountMinor, this.categoryId, this.incomeSourceId, this.counterpartyId, this.counterpartyName, this.paymentMethod, this.description = '', this.note, required this.schedule, required this.mode, this.noticeMinute});
  

@override final  String? id;
@override final  String name;
@override final  TransactionKind kind;
@override final  String accountId;
@override final  String? toAccountId;
@override final  int amountMinor;
@override final  int? toAmountMinor;
@override final  String? categoryId;
@override final  String? incomeSourceId;
@override final  String? counterpartyId;
@override final  String? counterpartyName;
@override final  PaymentMethod? paymentMethod;
@override@JsonKey() final  String description;
@override final  String? note;
@override final  RecurringSchedule schedule;
@override final  RecurringMode mode;
@override final  int? noticeMinute;

/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecurringRuleDraftCopyWith<_RecurringRuleDraft> get copyWith => __$RecurringRuleDraftCopyWithImpl<_RecurringRuleDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecurringRuleDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.toAccountId, toAccountId) || other.toAccountId == toAccountId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.toAmountMinor, toAmountMinor) || other.toAmountMinor == toAmountMinor)&&(identical(other.categoryId, categoryId) || other.categoryId == categoryId)&&(identical(other.incomeSourceId, incomeSourceId) || other.incomeSourceId == incomeSourceId)&&(identical(other.counterpartyId, counterpartyId) || other.counterpartyId == counterpartyId)&&(identical(other.counterpartyName, counterpartyName) || other.counterpartyName == counterpartyName)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&(identical(other.description, description) || other.description == description)&&(identical(other.note, note) || other.note == note)&&(identical(other.schedule, schedule) || other.schedule == schedule)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.noticeMinute, noticeMinute) || other.noticeMinute == noticeMinute));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,kind,accountId,toAccountId,amountMinor,toAmountMinor,categoryId,incomeSourceId,counterpartyId,counterpartyName,paymentMethod,description,note,schedule,mode,noticeMinute);
}

@override
String toString() {
    return 'RecurringRuleDraft(id: $id, name: $name, kind: $kind, accountId: $accountId, toAccountId: $toAccountId, amountMinor: $amountMinor, toAmountMinor: $toAmountMinor, categoryId: $categoryId, incomeSourceId: $incomeSourceId, counterpartyId: $counterpartyId, counterpartyName: $counterpartyName, paymentMethod: $paymentMethod, description: $description, note: $note, schedule: $schedule, mode: $mode, noticeMinute: $noticeMinute)';
}


}

/// @nodoc
abstract mixin class _$RecurringRuleDraftCopyWith<$Res> implements $RecurringRuleDraftCopyWith<$Res> {
  factory _$RecurringRuleDraftCopyWith(_RecurringRuleDraft value, $Res Function(_RecurringRuleDraft) _then) = __$RecurringRuleDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, String name, TransactionKind kind, String accountId, String? toAccountId, int amountMinor, int? toAmountMinor, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, String description, String? note, RecurringSchedule schedule, RecurringMode mode, int? noticeMinute
});


@override $RecurringScheduleCopyWith<$Res> get schedule;

}
/// @nodoc
class __$RecurringRuleDraftCopyWithImpl<$Res>
    implements _$RecurringRuleDraftCopyWith<$Res> {
  __$RecurringRuleDraftCopyWithImpl(this._self, this._then);

  final _RecurringRuleDraft _self;
  final $Res Function(_RecurringRuleDraft) _then;

/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? kind = null,Object? accountId = null,Object? toAccountId = freezed,Object? amountMinor = null,Object? toAmountMinor = freezed,Object? categoryId = freezed,Object? incomeSourceId = freezed,Object? counterpartyId = freezed,Object? counterpartyName = freezed,Object? paymentMethod = freezed,Object? description = null,Object? note = freezed,Object? schedule = null,Object? mode = null,Object? noticeMinute = freezed,}) {
  return _then(_RecurringRuleDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TransactionKind,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,toAccountId: freezed == toAccountId ? _self.toAccountId : toAccountId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,toAmountMinor: freezed == toAmountMinor ? _self.toAmountMinor : toAmountMinor // ignore: cast_nullable_to_non_nullable
as int?,categoryId: freezed == categoryId ? _self.categoryId : categoryId // ignore: cast_nullable_to_non_nullable
as String?,incomeSourceId: freezed == incomeSourceId ? _self.incomeSourceId : incomeSourceId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyId: freezed == counterpartyId ? _self.counterpartyId : counterpartyId // ignore: cast_nullable_to_non_nullable
as String?,counterpartyName: freezed == counterpartyName ? _self.counterpartyName : counterpartyName // ignore: cast_nullable_to_non_nullable
as String?,paymentMethod: freezed == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as RecurringSchedule,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as RecurringMode,noticeMinute: freezed == noticeMinute ? _self.noticeMinute : noticeMinute // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of RecurringRuleDraft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecurringScheduleCopyWith<$Res> get schedule {
  
  return $RecurringScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}
}

// dart format on
