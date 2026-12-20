import 'package:freezed_annotation/freezed_annotation.dart';

import 'lock_record.dart';

part 'app_lock_state.freezed.dart';

@freezed
abstract class AppLockState with _$AppLockState {
  const factory AppLockState({
    LockRecord? record,

    /// Something is stored but cannot be read: only a new PIN, after
    /// confirming the account, opens the app.
    @Default(false) bool unreadable,
    @Default(false) bool locked,

    /// A PIN is being checked.
    @Default(false) bool checking,
  }) = _AppLockState;

  const AppLockState._();

  bool get enabled => record != null || unreadable;
}

enum PinAttempt {
  accepted,
  rejected,
  waiting,
  busy,

  /// The attempt could not be saved, so the PIN was not checked.
  failed,
}
