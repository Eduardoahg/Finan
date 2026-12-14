# Login obligatorio, aviso sin conexión, pago por transferencia y selector de categorías — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** With cloud configured, the app opens on a Welcome gate (sign in / create account, two screens) unless a session is stored; it shows an offline banner. Paying someone by bank transfer is guided to an expense, and categories are chosen with a visual picker.

**Architecture:** The auth repository gains a synchronous `current` state and an `AuthMode`. go_router redirects on it and refreshes on `authStateProvider`. A pure-Dart `ConnectivityMonitor` runs an injected Supabase probe. Form changes stay inside `transaction_form_page.dart`, plus a new `categories/presentation/category_picker.dart`.

**Tech Stack:** Flutter 3.50, Dart 3.14, Riverpod 3 (riverpod_generator), go_router, Drift, supabase_flutter 2.18 (already a dependency), material_ui.

**Spec:** `docs/superpowers/specs/2026-12-13-login-gate-transfer-categories-design.md`

## Global Constraints

- **No new packages or dependency changes.** Only adding the asset entry `assets/branding/logo.png` to `pubspec.yaml` `flutter: assets:` is allowed.
- **Material import:** use `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- **Text:** all new UI text goes in `lib/l10n/app_es.arb` and is read with `context.l10n`. Code, identifiers and commits are in English, using Conventional Commits.
- **Theme:** use only tokens from `lib/core/theme/`, with no loose hex colors. The offline banner uses the alert (amber) semantic color plus an icon and text.
- **Logging:** `AppLogger` only, never `print`. Never log emails, tokens or amounts.
- **Layers:** `domain` is pure Dart. Widgets never call the DB or the network directly; they go through providers and repositories that return `Result`.
- **Cloud off:** with `cloudEnabled == false`, nothing changes from today: no gate, no banner, no `/welcome` routes. Existing tests rely on this.
- **Sensitive values:** the email and the mode travel in go_router `extra`, never in the URL.
- **Done means:** `dart run build_runner build`, then `flutter analyze` with 0 issues, then `flutter test` all green. Report the real output.
- **Exact copy (Spanish), verbatim from the spec:**
  - Offline banner: "Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión."
  - Unknown account: "No encontramos una cuenta con ese correo"
  - Transfer segment: "Entre mis cuentas"
  - Hint: "¿Le pagaste a alguien por transferencia? Regístralo como gasto."
  - Hint button: "Registrar como gasto"
  - Counterparty label: "Pagado a (opcional)"
  - Description helper: "Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste."

## Review Focus

1. **Cold start with a stored session and no network.** The app must land on Home, not on Welcome, on the first frame. Test: the router test with a fake repo whose `current` is `signedIn` and the monitor offline lands on `/`.
2. **Sign-out or account deletion while deep inside the app** (e.g. on `/more/account`). The user must end up on `/welcome`, and back navigation must not return into the app. Test: in Task 3, sign out from the account page and expect `WelcomePage`.
3. **Unknown email on sign-in.** The user sees the not-found message plus a "Crear cuenta" button that carries the email over. Test: in Task 3, a fake repo returns `AccountNotFoundFailure`, then a tap prefills the sign-up page.
4. **Opening `/welcome/code` with no `extra`** (deep link or web reload). It redirects to `/welcome` without crashing. Test: in Task 3.
5. **Closing the category picker without choosing.** The current selection is kept and not cleared. Test: in Task 5.

---

### Task 1: Auth mode, synchronous state, account-not-found

**Files:**
- Modify: `lib/core/result/result.dart` (add the failure)
- Modify: `lib/features/auth/domain/auth_repository.dart`
- Modify: `lib/features/auth/data/auth_gateway.dart`
- Modify: `lib/features/auth/data/supabase_auth_gateway.dart`
- Modify: `lib/features/auth/data/gateway_auth_repository.dart`
- Create: `lib/features/auth/domain/auth_mode.dart`
- Test: `test/features/auth/data/gateway_auth_repository_test.dart` (extend its fake gateway)

**Interfaces:**
- Produces:
  - `enum AuthMode { signIn, signUp }` in `auth_mode.dart`.
  - `final class AccountNotFoundFailure extends Failure`, with default message 'No encontramos una cuenta con ese correo'.
  - `AuthRepository`:
    - New getter `AuthState get current` (synchronous, the latest known state).
    - `Future<Result<void>> requestCode(String email, {required AuthMode mode})` replaces the one-arg form.
  - `AuthGateway`:
    - `Future<void> sendOtp(String email, {required bool createUser})`.
    - New getter `({String email, String userId})? get currentUser`.
  - `SupabaseAuthGateway.currentUser` reads `_auth.currentSession`. `sendOtp` passes `shouldCreateUser: createUser`.

- [ ] **Step 1: Write failing tests** in `gateway_auth_repository_test.dart`:
  - `current reflects stored session before any listener`: fake gateway with `currentUser` = (email 'a@b.co', userId 'u1'), new repo, so `repo.current` == `AuthState.signedIn(email: 'a@b.co', userId: 'u1')`. With `currentUser` null, `current` == `AuthState.local()`.
  - `requestCode signIn sends createUser false` and `requestCode signUp sends createUser true`: the fake records the flag.
  - `signIn with unknown email maps to AccountNotFoundFailure`: the fake throws `AuthApiException('Signups not allowed for otp', statusCode: '422', code: 'otp_disabled')`, so the result is `Err` with an `AccountNotFoundFailure`. The same exception in `signUp` mode maps to `AuthFailure`.
  - `current is codeSent after requestCode succeeds`.
- [ ] **Step 2:** Run `flutter test test/features/auth/data/gateway_auth_repository_test.dart`. Expected: FAIL (compile errors).
- [ ] **Step 3: Implement.**
  - `current`: if no event has arrived yet, derive the state from `_gateway.currentUser` (with `_pendingEmail`); otherwise return `_last`. Initialize `_last` from `currentUser` in the constructor.
  - Account-not-found detection: only in `signIn` mode, when the `AuthException` has `code == 'otp_disabled'` or a message containing 'Signups not allowed'.
  - Grep `lib/` for exhaustive `switch` over `Failure`. Add a case for the new failure wherever the compiler requires one.
  - Update all callers of `requestCode` to pass a mode. Today that is `sign_in_email_page.dart` and `sign_in_code_page.dart` (resend). Use `AuthMode.signUp` as a temporary value; Task 3 replaces these pages.
- [ ] **Step 4:** Run `dart run build_runner build`, then `flutter analyze`, then `flutter test test/features/auth`. Expected: PASS, with 0 analyzer issues.
- [ ] **Step 5: Commit:** `feat(auth): sign-in vs sign-up modes and synchronous auth state`

---

### Task 2: Connectivity monitor and offline banner

**Files:**
- Create: `lib/core/connectivity/connectivity_monitor.dart`
- Create: `lib/core/supabase/supabase_probe.dart`
- Modify: `lib/features/auth/providers.dart` (provider)
- Create: `lib/features/auth/presentation/offline_banner.dart`
- Modify: `lib/app/app.dart` (insert the banner in `builder`)
- Modify: `lib/l10n/app_es.arb`
- Test: `test/core/connectivity/connectivity_monitor_test.dart`, `test/features/auth/presentation/offline_banner_test.dart`

**Interfaces:**
- Produces:
  - `class ConnectivityMonitor`:
    - Constructor: `ConnectivityMonitor(Future<bool> Function() probe, {Duration onlineInterval = const Duration(seconds: 60), Duration offlineInterval = const Duration(seconds: 15)})`.
    - `Stream<bool> watchOnline()` emits only on change, replays the latest value to new listeners, and starts as `true` (optimistic, so no flash on start).
    - `Future<void> checkNow()`.
    - `void dispose()`.
  - `Future<bool> probeSupabase(SupabaseClient client)` runs `from('accounts').select('id').limit(1)` with a 5 s `timeout`:
    - returns `true` on success or on `PostgrestException`;
    - returns `false` on any other error or on timeout.
  - `@Riverpod(keepAlive: true) Stream<bool> online(Ref ref)`, in `features/auth/providers.dart`:
    - when cloud is off, yields `true` only;
    - otherwise builds a monitor over `probeSupabase(Supabase.instance.client)` and disposes it with the ref.
  - Override seam for tests: `@Riverpod(keepAlive: true) ConnectivityMonitor? connectivityMonitor(Ref ref)`. It returns `null` when cloud is off, and `online` reads it.
  - `class OfflineBanner extends ConsumerWidget`:
    - Constructor: `OfflineBanner({required Widget child})`.
    - When `onlineProvider` is `false` and cloud is enabled, renders a `Column` with a `Material` strip (amber token, `Icons.cloud_off`, the exact banner copy) above an `Expanded` child.
    - The strip consumes the top safe area. Wrap the child in `MediaQuery.removePadding(removeTop: true)` while the strip shows.
    - Calls `checkNow` on app resume via `AppLifecycleListener`.

- [ ] **Step 1: Write failing tests** (monitor, `fake_async`; if `fake_async` is not a direct dev dependency, use `FakeAsync` from `package:flutter_test` via `testWidgets`/`tester.pump` or quiver-free timers — do not add packages):
  - probe true → emits `true` once, with no duplicate emissions;
  - probe false → emits `false`;
  - after it flips back to true within 15 s, emits `true`;
  - `checkNow` triggers an immediate probe;
  - no probes run after `dispose`.
- [ ] **Step 2: Write the failing banner widget test.** Override `cloudEnabledProvider` to `true` and `onlineProvider` with `Stream.value(false)`. Expect the banner text and the `cloud_off` icon. With `true`, there is no banner. With cloud off, there is no banner either.
- [ ] **Step 3:** Run both tests. Expected: FAIL.
- [ ] **Step 4: Implement the four units.** Wire them in `FinanApp.builder`: `RecurringRunner(child: OfflineBanner(child: child))`.
- [ ] **Step 5:** Run `dart run build_runner build`, `flutter analyze` and `flutter test`. Expected: all green.
- [ ] **Step 6: Commit:** `feat(app): offline banner backed by a server probe`

---

### Task 3: Welcome gate, sign-in and sign-up screens, router

**Files:**
- Create: `lib/features/auth/presentation/welcome_page.dart`
- Create: `lib/features/auth/presentation/auth_email_page.dart`. This is one widget used by both modes, and replaces `sign_in_email_page.dart`, which is deleted.
- Modify: `lib/features/auth/presentation/sign_in_code_page.dart`. Rename the file to `auth_code_page.dart` and the class to `AuthCodePage`; it takes the mode.
- Modify: `lib/features/auth/presentation/account_page.dart`. Remove the sign-in UI; signed-in actions only.
- Modify: `lib/app/router.dart`
- Modify: `lib/features/settings/presentation/more_page.dart`. Keep the account entry; it now always means the signed-in account page.
- Modify: `pubspec.yaml`. Add the asset `assets/branding/logo.png` and nothing else.
- Modify: `lib/l10n/app_es.arb`
- Test: rewrite `test/features/auth/presentation/account_flow_test.dart`, and add `test/app/auth_gate_test.dart`

**Interfaces:**
- Consumes:
  - From Task 1: `AuthMode`, `AuthRepository.current`, `requestCode(email, mode:)`, `AccountNotFoundFailure`.
- Produces:
  - Routes:
    - `Routes.welcome = '/welcome'`
    - `Routes.signIn = '/welcome/sign-in'`
    - `Routes.signUp = '/welcome/sign-up'`
    - `Routes.authCode = '/welcome/code'`
    - `Routes.signInEmail` and `Routes.signInCode` are removed.
  - `class AuthCodeArgs { final String email; final AuthMode mode; }` is passed as `extra` to `authCode`.
  - `AuthEmailPage({required AuthMode mode, String? initialEmail})`. `signUp` receives `initialEmail` through `extra` as a `String`.

- [ ] **Step 1: Write failing tests**
  - `auth_gate_test.dart`. Build `FinanApp` with `cloudEnabledProvider` set to true, a fake `AuthRepository` (`current` plus a controllable stream), and `connectivityMonitor` overridden to `null`.
    - Signed out: the first frame shows `WelcomePage`.
    - Signed in: the first frame shows the Home page, even when `onlineProvider` is false.
    - Emitting `local` from the stream while on `/more/account` shows `WelcomePage`.
    - Navigating to `/welcome/code` without `extra` lands on `WelcomePage`.
    - Emitting `signedIn` while on `/welcome/code` lands on Home.
  - `account_flow_test.dart`:
    - Welcome → "Iniciar sesión" → enter email → "Enviar código" calls `requestCode` with `AuthMode.signIn`, then goes to the code page.
    - Welcome → "Crear cuenta" sends `AuthMode.signUp`.
    - Sign-in with `AccountNotFoundFailure` shows 'No encontramos una cuenta con ese correo'. Tapping its "Crear cuenta" button opens sign-up with the email prefilled.
    - Account page "Cerrar sesión" results in Welcome.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - Router redirect, applied only when cloud is enabled:
    ```
    signedIn = ref.read(authRepositoryProvider).current is AuthSignedIn
    inWelcome = path == Routes.welcome || path.startsWith('${Routes.welcome}/')
    !signedIn && !inWelcome → Routes.welcome
    signedIn && inWelcome   → Routes.home
    ```
  - Pass `refreshListenable`: a `ValueNotifier<int>` bumped from `ref.listen(authStateProvider, …)`, disposed with the ref.
  - Make the `/welcome` routes top-level `GoRoute`s outside the shell, on `_rootKey`.
  - Welcome page layout, top to bottom:
    1. Logo `Image.asset('assets/branding/logo.png', cacheWidth: 512)` on a white rounded card, with max width 240.
    2. `FilledButton` "Iniciar sesión".
    3. `OutlinedButton` "Crear cuenta".
  - Email page layout:
    - Title: "Iniciar sesión" or "Crear cuenta".
    - Email field.
    - `FilledButton` "Enviar código".
    - On `AccountNotFoundFailure`: show the message plus a `TextButton` "Crear cuenta" that does `context.go(Routes.signUp, extra: email)`.
  - Keep the existing busy and validation behavior.
- [ ] **Step 4:** Run `dart run build_runner build`, `flutter analyze` and `flutter test`. Expected: all green.
- [ ] **Step 5: Commit:** `feat(auth): welcome gate with separate sign-in and sign-up`

---

### Task 4: Pay-by-transfer guidance in the transaction form

**Files:**
- Modify: `lib/features/transactions/presentation/transaction_form_page.dart` (segment ~l.482, counterparty ~l.743, description ~l.592)
- Modify: `lib/l10n/app_es.arb`
- Test: `test/features/transactions/presentation/transaction_form_transfer_hint_test.dart`

**Interfaces:**
- Consumes: the existing `PaymentMethod.bankTransfer` and `TransactionKind`. The enum labels are unchanged.

- [ ] **Step 1: Write failing widget tests** (Drift memory DB per CLAUDE.md helpers):
  - The segment shows "Entre mis cuentas" and no "Transferencia" segment label.
  - Selecting it shows the hint and the "Registrar como gasto" button.
  - Tapping the button selects Gasto with method "Transferencia bancaria". The typed amount is kept, and the hint is gone.
  - Gasto + "Transferencia bancaria" shows the "Pagado a (opcional)" label and the security helper text.
  - Gasto + "Efectivo" shows "Comercio (opcional)" and no helper text.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - The hint is a small card with the transfer token color, an info icon, the text and a `TextButton`.
  - It calls the same kind-change path as tapping the segment, then sets `_paymentMethod = PaymentMethod.bankTransfer`.
  - The helper uses `InputDecoration.helperText` with `helperMaxLines: 2`.
- [ ] **Step 4:** Run `flutter analyze` and `flutter test`. Expected: all green.
- [ ] **Step 5: Commit:** `feat(transactions): guide paying someone by bank transfer as an expense`

---

### Task 5: Visual category picker with recents

**Files:**
- Modify: `lib/features/transactions/domain/transaction_repository.dart`
- Modify: `lib/features/transactions/data/drift_transaction_repository.dart`
- Modify: `lib/features/transactions/providers.dart`
- Create: `lib/features/categories/presentation/category_picker.dart`
- Modify: `lib/features/transactions/presentation/transaction_form_page.dart` (replace `_categoryDropdown`)
- Modify: `lib/l10n/app_es.arb`
- Test: `test/features/transactions/data/recent_category_ids_test.dart`, `test/features/categories/presentation/category_picker_test.dart`

**Interfaces:**
- Produces:
  - `Stream<List<String>> watchRecentCategoryIds(TransactionKind kind, {int limit = 6})`:
    - Returns distinct non-null `categoryId`s of non-deleted transactions of that kind.
    - Ordered by their latest `occurredAt` descending, then `createdAt` descending.
    - Uses the typed Drift API (`selectOnly` + `groupBy` + `max(occurredAt)`); no raw SQL strings.
  - `@riverpod Stream<List<String>> recentCategoryIds(Ref ref, TransactionKind kind)`.
  - `Future<({String? id})?> showCategoryPicker(BuildContext context, {required CategoryKind kind, required TransactionKind txKind, String? selectedId})`:
    - Returns `null` when cancelled, and `(id: null)` for "Sin categoría".
    - Shows a bottom sheet below 600 dp width and a `Dialog` (max width 560) at or above it.
  - `CategoryPickerField({required CategoryKind kind, required TransactionKind txKind, required String? value, required ValueChanged<String?> onChanged, String? errorText})`:
    - An `InputDecorator`-styled tappable field labelled "Categoría".

- [ ] **Step 1: Write failing tests.**
  - Repository test (memory DB):
    - Seed 3 expense transactions with categories A (old), B, then A again (newest), plus one deleted transaction with C and one income with D.
    - `watchRecentCategoryIds(expense)` first emits `[A, B]`.
    - `limit: 1` → `[A]`.
  - Picker test:
    - Typing "comi" in search shows only categories whose name or a child's name matches, case- and accent-insensitive ('Comida' matches 'comi' and 'COMÍ').
    - Tapping a root without children returns its id.
    - Tapping a root with children shows chips "<root> (general)" and its children. Tapping a child returns the child id.
    - Recents appear in order, and only categories of the given kind that are not archived.
    - "Sin categoría" returns `(id: null)`.
    - Dismissing returns `null`, and the field keeps its previous value.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - Root tiles: `TokenAvatar(icon: AppIcons.of(c.icon), color: colors.token(c.colorToken))` + name, in a `Wrap` or `GridView` with max cross-axis extent 104.
  - Accent folding: a small private helper that maps áéíóúüñ to aeiouun after `toLowerCase()`.
  - In the form, replace `_categoryDropdown(...)` with `CategoryPickerField`. Keep the `_errors['category']` wiring, and keep the dropdown's valid-id check (an id that is no longer in the list is shown as "Sin categoría").
- [ ] **Step 4:** Run `dart run build_runner build`, `flutter analyze` and `flutter test`. Expected: all green.
- [ ] **Step 5: Commit:** `feat(categories): visual category picker with search and recents`

---

### Task 6: Docs and three-platform build

**Files:**
- Modify: `docs/ARCHITECTURE.md`:
  - §5 auth subsection (~l.257-276 and ~l.355-359): the gate; Solo Local mode only without cloud config (development); the offline banner and its probe.
  - Mention the category picker and the transfer guidance where the transaction form is described.
- Modify: `docs/ROADMAP.md`: Phase 4 entry noting this delivery.
- Modify: `docs/SUPABASE_SETUP.md`: the manual test now starts at the Welcome screen, and covers sign-in for an unknown email and sign-up.

- [ ] **Step 1: Edit the three docs** to match the spec. Keep Spanish prose, and do not touch unrelated sections.
- [ ] **Step 2: Run each and confirm success:**
  - `flutter build apk --debug`
  - `flutter build windows --debug`
  - `flutter build web`
- [ ] **Step 3: Run the checks:** `flutter analyze` must report "No issues found!", and `flutter test` must report "All tests passed!".
- [ ] **Step 4: Commit:** `docs: welcome gate, offline banner, transfer guidance and category picker`
