// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'goal.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Goal {

 String get id; String get name; int get targetMinor; String get currencyCode; String get accountId; String get startOn; String? get deadline; GoalStatus get status; String? get achievedOn; String get colorToken; String? get icon; String? get notes;/// Sum of the goal's live contributions.
 int get progressMinor;
/// Create a copy of Goal
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoalCopyWith<Goal> get copyWith => _$GoalCopyWithImpl<Goal>(this as Goal, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Goal;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Goal&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.targetMinor, _this.targetMinor) || other.targetMinor == _this.targetMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.deadline, _this.deadline) || other.deadline == _this.deadline)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.achievedOn, _this.achievedOn) || other.achievedOn == _this.achievedOn)&&(identical(other.colorToken, _this.colorToken) || other.colorToken == _this.colorToken)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.progressMinor, _this.progressMinor) || other.progressMinor == _this.progressMinor));
}


@override
int get hashCode {
  final _this = this as Goal;
  return Object.hash(runtimeType,_this.id,_this.name,_this.targetMinor,_this.currencyCode,_this.accountId,_this.startOn,_this.deadline,_this.status,_this.achievedOn,_this.colorToken,_this.icon,_this.notes,_this.progressMinor);
}

@override
String toString() {
  final _this = this as Goal;
  return 'Goal(id: ${_this.id}, name: ${_this.name}, targetMinor: ${_this.targetMinor}, currencyCode: ${_this.currencyCode}, accountId: ${_this.accountId}, startOn: ${_this.startOn}, deadline: ${_this.deadline}, status: ${_this.status}, achievedOn: ${_this.achievedOn}, colorToken: ${_this.colorToken}, icon: ${_this.icon}, notes: ${_this.notes}, progressMinor: ${_this.progressMinor})';
}


}

/// @nodoc
abstract mixin class $GoalCopyWith<$Res>  {
  factory $GoalCopyWith(Goal value, $Res Function(Goal) _then) = _$GoalCopyWithImpl;
@useResult
$Res call({
 String id, String name, int targetMinor, String currencyCode, String accountId, String startOn, String? deadline, GoalStatus status, String? achievedOn, String colorToken, String? icon, String? notes, int progressMinor
});




}
/// @nodoc
class _$GoalCopyWithImpl<$Res>
    implements $GoalCopyWith<$Res> {
  _$GoalCopyWithImpl(this._self, this._then);

  final Goal _self;
  final $Res Function(Goal) _then;

/// Create a copy of Goal
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? targetMinor = null,Object? currencyCode = null,Object? accountId = null,Object? startOn = null,Object? deadline = freezed,Object? status = null,Object? achievedOn = freezed,Object? colorToken = null,Object? icon = freezed,Object? notes = freezed,Object? progressMinor = null,}) {
  return _then(Goal(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,targetMinor: null == targetMinor ? _self.targetMinor : targetMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GoalStatus,achievedOn: freezed == achievedOn ? _self.achievedOn : achievedOn // ignore: cast_nullable_to_non_nullable
as String?,colorToken: null == colorToken ? _self.colorToken : colorToken // ignore: cast_nullable_to_non_nullable
as String,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,progressMinor: null == progressMinor ? _self.progressMinor : progressMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Goal].
extension GoalPatterns on Goal {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Goal value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Goal() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Goal value)  $default,){
final _that = this;
switch (_that) {
case _Goal():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Goal value)?  $default,){
final _that = this;
switch (_that) {
case _Goal() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  GoalStatus status,  String? achievedOn,  String colorToken,  String? icon,  String? notes,  int progressMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Goal() when $default != null:
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.status,_that.achievedOn,_that.colorToken,_that.icon,_that.notes,_that.progressMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  GoalStatus status,  String? achievedOn,  String colorToken,  String? icon,  String? notes,  int progressMinor)  $default,) {final _that = this;
switch (_that) {
case _Goal():
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.status,_that.achievedOn,_that.colorToken,_that.icon,_that.notes,_that.progressMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  GoalStatus status,  String? achievedOn,  String colorToken,  String? icon,  String? notes,  int progressMinor)?  $default,) {final _that = this;
switch (_that) {
case _Goal() when $default != null:
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.status,_that.achievedOn,_that.colorToken,_that.icon,_that.notes,_that.progressMinor);case _:
  return null;

}
}

}

/// @nodoc


class _Goal implements Goal {
  const _Goal({required this.id, required this.name, required this.targetMinor, required this.currencyCode, required this.accountId, required this.startOn, this.deadline, required this.status, this.achievedOn, required this.colorToken, this.icon, this.notes, required this.progressMinor});
  

@override final  String id;
@override final  String name;
@override final  int targetMinor;
@override final  String currencyCode;
@override final  String accountId;
@override final  String startOn;
@override final  String? deadline;
@override final  GoalStatus status;
@override final  String? achievedOn;
@override final  String colorToken;
@override final  String? icon;
@override final  String? notes;
/// Sum of the goal's live contributions.
@override final  int progressMinor;

/// Create a copy of Goal
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoalCopyWith<_Goal> get copyWith => __$GoalCopyWithImpl<_Goal>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Goal&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.targetMinor, targetMinor) || other.targetMinor == targetMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.deadline, deadline) || other.deadline == deadline)&&(identical(other.status, status) || other.status == status)&&(identical(other.achievedOn, achievedOn) || other.achievedOn == achievedOn)&&(identical(other.colorToken, colorToken) || other.colorToken == colorToken)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.progressMinor, progressMinor) || other.progressMinor == progressMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,targetMinor,currencyCode,accountId,startOn,deadline,status,achievedOn,colorToken,icon,notes,progressMinor);
}

@override
String toString() {
    return 'Goal(id: $id, name: $name, targetMinor: $targetMinor, currencyCode: $currencyCode, accountId: $accountId, startOn: $startOn, deadline: $deadline, status: $status, achievedOn: $achievedOn, colorToken: $colorToken, icon: $icon, notes: $notes, progressMinor: $progressMinor)';
}


}

/// @nodoc
abstract mixin class _$GoalCopyWith<$Res> implements $GoalCopyWith<$Res> {
  factory _$GoalCopyWith(_Goal value, $Res Function(_Goal) _then) = __$GoalCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int targetMinor, String currencyCode, String accountId, String startOn, String? deadline, GoalStatus status, String? achievedOn, String colorToken, String? icon, String? notes, int progressMinor
});




}
/// @nodoc
class __$GoalCopyWithImpl<$Res>
    implements _$GoalCopyWith<$Res> {
  __$GoalCopyWithImpl(this._self, this._then);

  final _Goal _self;
  final $Res Function(_Goal) _then;

/// Create a copy of Goal
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? targetMinor = null,Object? currencyCode = null,Object? accountId = null,Object? startOn = null,Object? deadline = freezed,Object? status = null,Object? achievedOn = freezed,Object? colorToken = null,Object? icon = freezed,Object? notes = freezed,Object? progressMinor = null,}) {
  return _then(_Goal(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,targetMinor: null == targetMinor ? _self.targetMinor : targetMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GoalStatus,achievedOn: freezed == achievedOn ? _self.achievedOn : achievedOn // ignore: cast_nullable_to_non_nullable
as String?,colorToken: null == colorToken ? _self.colorToken : colorToken // ignore: cast_nullable_to_non_nullable
as String,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,progressMinor: null == progressMinor ? _self.progressMinor : progressMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$GoalContribution {

 String get id; String get goalId; ContributionKind get kind; String? get transactionId; int get amountMinor; String get occurredOn;
/// Create a copy of GoalContribution
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoalContributionCopyWith<GoalContribution> get copyWith => _$GoalContributionCopyWithImpl<GoalContribution>(this as GoalContribution, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GoalContribution;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoalContribution&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.goalId, _this.goalId) || other.goalId == _this.goalId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.transactionId, _this.transactionId) || other.transactionId == _this.transactionId)&&(identical(other.amountMinor, _this.amountMinor) || other.amountMinor == _this.amountMinor)&&(identical(other.occurredOn, _this.occurredOn) || other.occurredOn == _this.occurredOn));
}


@override
int get hashCode {
  final _this = this as GoalContribution;
  return Object.hash(runtimeType,_this.id,_this.goalId,_this.kind,_this.transactionId,_this.amountMinor,_this.occurredOn);
}

@override
String toString() {
  final _this = this as GoalContribution;
  return 'GoalContribution(id: ${_this.id}, goalId: ${_this.goalId}, kind: ${_this.kind}, transactionId: ${_this.transactionId}, amountMinor: ${_this.amountMinor}, occurredOn: ${_this.occurredOn})';
}


}

/// @nodoc
abstract mixin class $GoalContributionCopyWith<$Res>  {
  factory $GoalContributionCopyWith(GoalContribution value, $Res Function(GoalContribution) _then) = _$GoalContributionCopyWithImpl;
@useResult
$Res call({
 String id, String goalId, ContributionKind kind, String? transactionId, int amountMinor, String occurredOn
});




}
/// @nodoc
class _$GoalContributionCopyWithImpl<$Res>
    implements $GoalContributionCopyWith<$Res> {
  _$GoalContributionCopyWithImpl(this._self, this._then);

  final GoalContribution _self;
  final $Res Function(GoalContribution) _then;

/// Create a copy of GoalContribution
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? goalId = null,Object? kind = null,Object? transactionId = freezed,Object? amountMinor = null,Object? occurredOn = null,}) {
  return _then(GoalContribution(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,goalId: null == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ContributionKind,transactionId: freezed == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,occurredOn: null == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [GoalContribution].
extension GoalContributionPatterns on GoalContribution {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoalContribution value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoalContribution() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoalContribution value)  $default,){
final _that = this;
switch (_that) {
case _GoalContribution():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoalContribution value)?  $default,){
final _that = this;
switch (_that) {
case _GoalContribution() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String goalId,  ContributionKind kind,  String? transactionId,  int amountMinor,  String occurredOn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoalContribution() when $default != null:
return $default(_that.id,_that.goalId,_that.kind,_that.transactionId,_that.amountMinor,_that.occurredOn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String goalId,  ContributionKind kind,  String? transactionId,  int amountMinor,  String occurredOn)  $default,) {final _that = this;
switch (_that) {
case _GoalContribution():
return $default(_that.id,_that.goalId,_that.kind,_that.transactionId,_that.amountMinor,_that.occurredOn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String goalId,  ContributionKind kind,  String? transactionId,  int amountMinor,  String occurredOn)?  $default,) {final _that = this;
switch (_that) {
case _GoalContribution() when $default != null:
return $default(_that.id,_that.goalId,_that.kind,_that.transactionId,_that.amountMinor,_that.occurredOn);case _:
  return null;

}
}

}

/// @nodoc


class _GoalContribution implements GoalContribution {
  const _GoalContribution({required this.id, required this.goalId, required this.kind, this.transactionId, required this.amountMinor, required this.occurredOn});
  

@override final  String id;
@override final  String goalId;
@override final  ContributionKind kind;
@override final  String? transactionId;
@override final  int amountMinor;
@override final  String occurredOn;

/// Create a copy of GoalContribution
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoalContributionCopyWith<_GoalContribution> get copyWith => __$GoalContributionCopyWithImpl<_GoalContribution>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoalContribution&&(identical(other.id, id) || other.id == id)&&(identical(other.goalId, goalId) || other.goalId == goalId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.amountMinor, amountMinor) || other.amountMinor == amountMinor)&&(identical(other.occurredOn, occurredOn) || other.occurredOn == occurredOn));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,goalId,kind,transactionId,amountMinor,occurredOn);
}

@override
String toString() {
    return 'GoalContribution(id: $id, goalId: $goalId, kind: $kind, transactionId: $transactionId, amountMinor: $amountMinor, occurredOn: $occurredOn)';
}


}

/// @nodoc
abstract mixin class _$GoalContributionCopyWith<$Res> implements $GoalContributionCopyWith<$Res> {
  factory _$GoalContributionCopyWith(_GoalContribution value, $Res Function(_GoalContribution) _then) = __$GoalContributionCopyWithImpl;
@override @useResult
$Res call({
 String id, String goalId, ContributionKind kind, String? transactionId, int amountMinor, String occurredOn
});




}
/// @nodoc
class __$GoalContributionCopyWithImpl<$Res>
    implements _$GoalContributionCopyWith<$Res> {
  __$GoalContributionCopyWithImpl(this._self, this._then);

  final _GoalContribution _self;
  final $Res Function(_GoalContribution) _then;

/// Create a copy of GoalContribution
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? goalId = null,Object? kind = null,Object? transactionId = freezed,Object? amountMinor = null,Object? occurredOn = null,}) {
  return _then(_GoalContribution(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,goalId: null == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ContributionKind,transactionId: freezed == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String?,amountMinor: null == amountMinor ? _self.amountMinor : amountMinor // ignore: cast_nullable_to_non_nullable
as int,occurredOn: null == occurredOn ? _self.occurredOn : occurredOn // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$GoalDraft {

/// Null when creating.
 String? get id; String get name; int get targetMinor; String get currencyCode; String get accountId; String get startOn; String? get deadline; String get colorToken; String? get icon; String? get notes;
/// Create a copy of GoalDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GoalDraftCopyWith<GoalDraft> get copyWith => _$GoalDraftCopyWithImpl<GoalDraft>(this as GoalDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GoalDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GoalDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.targetMinor, _this.targetMinor) || other.targetMinor == _this.targetMinor)&&(identical(other.currencyCode, _this.currencyCode) || other.currencyCode == _this.currencyCode)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.startOn, _this.startOn) || other.startOn == _this.startOn)&&(identical(other.deadline, _this.deadline) || other.deadline == _this.deadline)&&(identical(other.colorToken, _this.colorToken) || other.colorToken == _this.colorToken)&&(identical(other.icon, _this.icon) || other.icon == _this.icon)&&(identical(other.notes, _this.notes) || other.notes == _this.notes));
}


@override
int get hashCode {
  final _this = this as GoalDraft;
  return Object.hash(runtimeType,_this.id,_this.name,_this.targetMinor,_this.currencyCode,_this.accountId,_this.startOn,_this.deadline,_this.colorToken,_this.icon,_this.notes);
}

@override
String toString() {
  final _this = this as GoalDraft;
  return 'GoalDraft(id: ${_this.id}, name: ${_this.name}, targetMinor: ${_this.targetMinor}, currencyCode: ${_this.currencyCode}, accountId: ${_this.accountId}, startOn: ${_this.startOn}, deadline: ${_this.deadline}, colorToken: ${_this.colorToken}, icon: ${_this.icon}, notes: ${_this.notes})';
}


}

/// @nodoc
abstract mixin class $GoalDraftCopyWith<$Res>  {
  factory $GoalDraftCopyWith(GoalDraft value, $Res Function(GoalDraft) _then) = _$GoalDraftCopyWithImpl;
@useResult
$Res call({
 String? id, String name, int targetMinor, String currencyCode, String accountId, String startOn, String? deadline, String colorToken, String? icon, String? notes
});




}
/// @nodoc
class _$GoalDraftCopyWithImpl<$Res>
    implements $GoalDraftCopyWith<$Res> {
  _$GoalDraftCopyWithImpl(this._self, this._then);

  final GoalDraft _self;
  final $Res Function(GoalDraft) _then;

/// Create a copy of GoalDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? targetMinor = null,Object? currencyCode = null,Object? accountId = null,Object? startOn = null,Object? deadline = freezed,Object? colorToken = null,Object? icon = freezed,Object? notes = freezed,}) {
  return _then(GoalDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,targetMinor: null == targetMinor ? _self.targetMinor : targetMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,colorToken: null == colorToken ? _self.colorToken : colorToken // ignore: cast_nullable_to_non_nullable
as String,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GoalDraft].
extension GoalDraftPatterns on GoalDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GoalDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GoalDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GoalDraft value)  $default,){
final _that = this;
switch (_that) {
case _GoalDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GoalDraft value)?  $default,){
final _that = this;
switch (_that) {
case _GoalDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  String colorToken,  String? icon,  String? notes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GoalDraft() when $default != null:
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.colorToken,_that.icon,_that.notes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  String colorToken,  String? icon,  String? notes)  $default,) {final _that = this;
switch (_that) {
case _GoalDraft():
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.colorToken,_that.icon,_that.notes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String name,  int targetMinor,  String currencyCode,  String accountId,  String startOn,  String? deadline,  String colorToken,  String? icon,  String? notes)?  $default,) {final _that = this;
switch (_that) {
case _GoalDraft() when $default != null:
return $default(_that.id,_that.name,_that.targetMinor,_that.currencyCode,_that.accountId,_that.startOn,_that.deadline,_that.colorToken,_that.icon,_that.notes);case _:
  return null;

}
}

}

/// @nodoc


class _GoalDraft implements GoalDraft {
  const _GoalDraft({this.id, required this.name, required this.targetMinor, required this.currencyCode, required this.accountId, required this.startOn, this.deadline, this.colorToken = 'slate', this.icon, this.notes});
  

/// Null when creating.
@override final  String? id;
@override final  String name;
@override final  int targetMinor;
@override final  String currencyCode;
@override final  String accountId;
@override final  String startOn;
@override final  String? deadline;
@override@JsonKey() final  String colorToken;
@override final  String? icon;
@override final  String? notes;

/// Create a copy of GoalDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GoalDraftCopyWith<_GoalDraft> get copyWith => __$GoalDraftCopyWithImpl<_GoalDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GoalDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.targetMinor, targetMinor) || other.targetMinor == targetMinor)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.startOn, startOn) || other.startOn == startOn)&&(identical(other.deadline, deadline) || other.deadline == deadline)&&(identical(other.colorToken, colorToken) || other.colorToken == colorToken)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.notes, notes) || other.notes == notes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,targetMinor,currencyCode,accountId,startOn,deadline,colorToken,icon,notes);
}

@override
String toString() {
    return 'GoalDraft(id: $id, name: $name, targetMinor: $targetMinor, currencyCode: $currencyCode, accountId: $accountId, startOn: $startOn, deadline: $deadline, colorToken: $colorToken, icon: $icon, notes: $notes)';
}


}

/// @nodoc
abstract mixin class _$GoalDraftCopyWith<$Res> implements $GoalDraftCopyWith<$Res> {
  factory _$GoalDraftCopyWith(_GoalDraft value, $Res Function(_GoalDraft) _then) = __$GoalDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, String name, int targetMinor, String currencyCode, String accountId, String startOn, String? deadline, String colorToken, String? icon, String? notes
});




}
/// @nodoc
class __$GoalDraftCopyWithImpl<$Res>
    implements _$GoalDraftCopyWith<$Res> {
  __$GoalDraftCopyWithImpl(this._self, this._then);

  final _GoalDraft _self;
  final $Res Function(_GoalDraft) _then;

/// Create a copy of GoalDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? targetMinor = null,Object? currencyCode = null,Object? accountId = null,Object? startOn = null,Object? deadline = freezed,Object? colorToken = null,Object? icon = freezed,Object? notes = freezed,}) {
  return _then(_GoalDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,targetMinor: null == targetMinor ? _self.targetMinor : targetMinor // ignore: cast_nullable_to_non_nullable
as int,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,startOn: null == startOn ? _self.startOn : startOn // ignore: cast_nullable_to_non_nullable
as String,deadline: freezed == deadline ? _self.deadline : deadline // ignore: cast_nullable_to_non_nullable
as String?,colorToken: null == colorToken ? _self.colorToken : colorToken // ignore: cast_nullable_to_non_nullable
as String,icon: freezed == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
