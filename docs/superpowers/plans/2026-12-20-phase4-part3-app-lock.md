# App Lock Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lock Finan with an app PIN on Android, Windows and Web, plus biometrics on Android.

**Architecture:** New feature `lib/features/app_lock`. A pure domain (policies and record), a secure-storage store, and one Riverpod notifier that owns the lock state. `AppLockGate` wraps everything in the `MaterialApp.router` builder and keeps the covered content alive but offstage.

**Tech Stack:** `cryptography` 2.9.0 (Argon2id), `local_auth` 3.0.4, `flutter_secure_storage`, Riverpod 3.

**Spec:** `docs/superpowers/specs/2026-12-20-phase4-part3-app-lock-design.md` (approved 2026-12-20).

## Global Constraints

- Only the two approved packages. No schema, Supabase or push changes.
- PIN: exactly 6 digits; reject one repeated digit and straight runs up or down.
- Waits: the 5th failure in a row waits 30 s, then 1 min, 5 min, 15 min, and 1 h from the 9th on. Never delete data.
- Auto-lock: immediately, 1 min (default), 5, 15. Idle on Windows/Web: 5 min.
- The PIN never reaches Drift, backups, sync or logs. An unreadable record stays locked.
- New UI text goes to `app_es.arb`; no raw colours; `material_ui`, not `flutter/material`.

## Review Focus

- Android back while locked: must not pop the page underneath (Task 4).
- A root snackbar or a dialog raised while locked: must not show (Task 4).
- Digits typed while a PIN is being checked: ignored, one attempt only (Task 3).
- The session ends while locked: Welcome shows, not a dead lock screen (Task 4).
- Secure storage refuses the write when turning the lock on: an error, and the lock stays off (Task 3).

---

### Task 1: Policies and record

**Files:** Create `lib/features/app_lock/domain/{pin_policy,attempt_policy,auto_lock_policy,lock_record}.dart`; tests mirror under `test/features/app_lock/domain/`.

**Interfaces (produces):**
- `enum PinProblem { length, repeated, sequence }`, `PinPolicy.check(String pin) -> PinProblem?`
- `AttemptPolicy.waitAfter(int failures) -> Duration`, `.remaining({required int failures, required int? blockedAtMs, required int nowMs}) -> Duration`, `.attemptsLeft(int failures) -> int`
- `enum AutoLockDelay { immediately, oneMinute, fiveMinutes, fifteenMinutes }` with `duration`; `AutoLockPolicy.shouldLock({required int leftAtMs, required int nowMs, required Duration after}) -> bool`, `AutoLockPolicy.idle`
- `PinHash(salt, hash, memoryKib, iterations, parallelism)` and `LockRecord(userId, pin, failures, blockedAtMs, biometrics, delay, hideOnBlur)`, with `toJson`/`LockRecord.tryParse(String) -> LockRecord?`

- [ ] Failing tests: `12345`/`1234567`/`12345a` → length; `111111` → repeated; `123456`, `654321` → sequence; `135790` → null. Waits for 4..10 failures = 0, 30 s, 1 min, 5 min, 15 min, 1 h, 1 h. `remaining` with `nowMs < blockedAtMs` = the whole wait. `shouldLock` at 59 999 ms false, 60 000 true, clock moved back true. Record round trip; malformed JSON, wrong version or a missing field → null.
- [ ] Run, see them fail. Implement. Run, pass. Commit `feat(lock): pin, attempt and auto-lock policies`.

### Task 2: Hash, store and biometrics

**Files:** Create `lib/features/app_lock/data/{argon2_pin_hasher,secure_lock_store,local_biometric_auth}.dart`, `domain/{pin_hasher,lock_store,biometric_auth}.dart`; modify `pubspec.yaml`.

**Interfaces (produces):**
- `PinHasher.hash(String pin) -> Future<PinHash>`, `.verify(String pin, PinHash) -> Future<bool>`
- `sealed StoredLock`: `NoLock`, `SavedLock(LockRecord)`, `UnreadableLock`; `LockStore.read() -> Future<StoredLock>`, `.write(LockRecord)`, `.delete()`; key `finan.app_lock`
- `BiometricAuth.available() -> Future<bool>`, `.authenticate() -> Future<bool>` (never throws)

- [ ] Failing tests: two hashes of one PIN differ; right PIN verifies, wrong does not; stored text does not contain the PIN; a store that throws or holds garbage → `UnreadableLock`; nothing stored → `NoLock`.
- [ ] Add packages, run, implement (Argon2id 19456 KiB, 2 iterations, 1 lane, 16-byte `Random.secure` salt, 32-byte hash, via `compute`; constant-time compare), pass, commit.

### Task 3: Lock controller

**Files:** Create `lib/features/app_lock/providers.dart`, `presentation/app_lock_controller.dart`; test `test/features/app_lock/app_lock_controller_test.dart` with fakes in `test/features/app_lock/fakes.dart`.

**Interfaces (produces):** `AppLockState({LockRecord? record, bool unreadable, bool locked, bool checking})`; notifier `AppLock` with `enable(pin) -> Future<Result<void>>`, `tryPin(pin) -> Future<PinAttempt>` (`accepted`, `rejected`, `waiting`, `busy`), `confirmPin(pin)` (same counting, does not unlock), `changePin`, `unlockWithBiometrics()`, `updateSettings(...)`, `lock()`, `identityConfirmed()`, `clear()`. Provider `initialLockProvider`.

- [ ] Failing tests: the failure is written before `verify` is called; 5th failure → `waiting`, and the right PIN is refused until 30 s pass; success resets to 0; a second `tryPin` during a check → `busy` and one failure only; a failed write in `enable` → `Err` and no record; biometrics unlock during a wait; `initialLock` saved → starts locked; another user signing in deletes the record.
- [ ] Implement, pass, commit.

### Task 4: Gate and lock screen

**Files:** Create `presentation/{app_lock_gate,lock_page,pin_pad}.dart`; modify `lib/app/app.dart`, `lib/app/bootstrap.dart`, `lib/l10n/app_es.arb`; test `presentation/app_lock_gate_test.dart`.

- [ ] Failing widget tests on `FinanApp`: Home is not findable onstage on the first frame; typing the PIN opens Home; a half-filled transaction form keeps its text across a lock; a dialog and a root snackbar stay hidden; Android back leaves the route alone; leaving for 59 s does not lock and 60 s does; Windows focus loss covers the content; 5 idle minutes lock on Windows and not on Android; physical digits work; session end shows Welcome.
- [ ] Implement: `Offstage` + `TickerMode` + `ExcludeFocus` around the child (tree shape never changes), own `ScaffoldMessenger` and `Navigator` for the lock page, `didPopRoute` registered in `initState` (before the router's). Pass, commit.

### Task 5: Forgotten PIN

**Files:** Modify `auth_repository.dart`, `gateway_auth_repository.dart`, `test/features/auth/fake_auth_repository.dart`; create `presentation/forgot_pin_page.dart`, `domain/mask_email.dart`.

**Interfaces (produces):** `AuthRepository.requestIdentityCode() -> Future<Result<void>>`, `.confirmIdentity(String code) -> Future<Result<void>>`.

- [ ] Failing tests: neither method emits a state; the code goes to the session's email without creating users; a different user id afterwards → `AuthFailure`; offline → `NetworkFailure`; in the UI, code then new PIN twice opens the app with the new PIN; the option is absent without cloud; the email shows masked.
- [ ] Implement, pass, commit.

### Task 6: Security page and account links

**Files:** Create `presentation/{security_page,set_pin_page}.dart`; modify `router.dart` (`/more/security`), `more_page.dart`, `account_page.dart`, `account_setup_page.dart`, `delete_account_dialog.dart`, `auth_code_page.dart`.

- [ ] Failing tests: turn on (PIN twice, mismatch message), turn off asks the PIN, change PIN, delay saved, biometrics switch only when available; signing out and deleting the account delete the record; signing in with a code leaves the app unlocked.
- [ ] Implement, pass, commit.

### Task 7: Device privacy and Android

**Files:** Create `lib/core/privacy/device_privacy.dart`; modify `privacy_mode.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `styles.xml` (both), the recurring notice builder's caller.

- [ ] Failing tests: "Ocultar montos" survives a restart; notices carry no amount while the lock is on; the screenshot switch calls the channel and is absent when not supported.
- [ ] Implement: `FlutterFragmentActivity`, `USE_BIOMETRIC`, `Theme.AppCompat.DayNight.NoActionBar`, channel `finan/privacy` (`canBlockScreenshots`, `setBlockScreenshots`). Pass, commit.

### Task 8: Verify

- [ ] `build_runner`, `flutter analyze`, `flutter test`, three builds.
- [ ] Emulator: PIN, fingerprint (`adb emu finger touch`), update installer still works after the activity change, hash time. Windows: typing, focus loss. Web: hash time.
- [ ] Update `ARCHITECTURE.md` §6.4, `ROADMAP.md`. Review the whole diff against the spec. Commit.
