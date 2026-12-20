import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../../../core/sync/remote_error.dart';
import '../domain/auth_input.dart';
import '../domain/auth_mode.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_state.dart';
import 'auth_gateway.dart';

class GatewayAuthRepository implements AuthRepository {
  GatewayAuthRepository(this._gateway) {
    final u = _gateway.currentUser;
    if (u != null && u.email.isNotEmpty) {
      _last = AuthState.signedIn(email: u.email, userId: u.userId);
      _sessionUserId = u.userId;
      _watched = u.userId;
    }
  }

  final AuthGateway _gateway;

  // Pending-code state lives here; the gateway only knows the session.
  String? _pendingEmail;
  AuthState _last = const AuthState.local();
  final StreamController<AuthState> _ctrl = StreamController<AuthState>.broadcast();
  final StreamController<String> _gone = StreamController<String>.broadcast();

  /// Account whose session is (or was last) held.
  String? _sessionUserId;

  /// Account whose session the gateway last reported as held; null once its
  /// end was seen.
  String? _watched;
  StreamSubscription<({String email, String userId})?>? _sub;
  bool _disposed = false;

  void _emit(AuthState s) {
    if (_disposed || s == _last) return;
    _last = s;
    _ctrl.add(s);
  }

  void _ensureListening() {
    _sub ??= _gateway.watchUser().listen(
      (u) {
        if (u == null || u.email.isEmpty) {
          final p = _pendingEmail;
          _emit(p == null ? const AuthState.local() : AuthState.codeSent(p));
          final dropped = _watched;
          _watched = null;
          if (dropped != null) unawaited(_checkDroppedSession(dropped));
        } else {
          _pendingEmail = null;
          _sessionUserId = u.userId;
          _watched = u.userId;
          _goneHandled.remove(u.userId);
          _emit(AuthState.signedIn(email: u.email, userId: u.userId));
        }
      },
      // A transient refresh failure: the session and the last known state
      // stay. It never says anything about the account.
      onError: (Object _) {},
    );
  }

  /// The session of [userId] ended. When the refresh was refused the SDK
  /// drops the session without saying why, so ask the server: only an
  /// explicit "this user does not exist" counts. Any other answer (expired
  /// token, revoked session) or no answer keeps the local data.
  Future<void> _checkDroppedSession(String userId) async {
    try {
      await _gateway.checkUser(userId);
    } on AuthException catch (err) {
      if (isAccountGoneError(code: err.code, statusCode: err.statusCode, message: err.message)) {
        await signOutGoneAccount(userId);
      }
    } on Object {
      // Not an answer from the auth server.
    }
  }

  @override
  AuthState get current {
    // Read the session synchronously so a just-verified code never shows a
    // stale state before the stream event arrives.
    final u = _gateway.currentUser;
    if (u != null && u.email.isNotEmpty) {
      return AuthState.signedIn(email: u.email, userId: u.userId);
    }
    final p = _pendingEmail;
    if (p != null) return AuthState.codeSent(p);
    return _last is AuthSignedIn ? const AuthState.local() : _last;
  }

  @override
  Stream<AuthState> watchState() {
    // Subscribe to the live stream in the same turn as the first value, so a
    // restored session emitted right after start is never dropped.
    late final StreamController<AuthState> out;
    StreamSubscription<AuthState>? live;
    out = StreamController<AuthState>(
      onListen: () {
        _ensureListening();
        out.add(_last);
        live = _ctrl.stream.listen(out.add, onDone: out.close);
      },
      onCancel: () => live?.cancel(),
    );
    return out.stream;
  }

  @override
  Future<Result<void>> requestCode(String email, {required AuthMode mode}) async {
    final e = normalizeEmail(email);
    if (e == null) {
      return const Err(ValidationFailure({'email': 'Escribe un correo válido'}));
    }
    try {
      await _gateway.sendOtp(e, createUser: mode == AuthMode.signUp);
    } on Object catch (err) {
      return Err(_map(err, signIn: mode == AuthMode.signIn));
    }
    _pendingEmail = e;
    _emit(AuthState.codeSent(e));
    return const Ok(null);
  }

  @override
  Future<Result<void>> verifyCode(String email, String code) async {
    final e = normalizeEmail(email);
    final c = normalizeOtp(code);
    if (e == null || c == null) {
      return Err(
        ValidationFailure({
          if (e == null) 'email': 'Escribe un correo válido',
          if (c == null) 'code': 'El código tiene 6 dígitos',
        }),
      );
    }
    try {
      await _gateway.verifyOtp(e, c);
    } on Object catch (err) {
      return Err(_map(err, invalidCode: true));
    }
    return const Ok(null);
  }

  @override
  Future<Result<void>> requestIdentityCode() async {
    final user = _gateway.currentUser;
    if (user == null || user.email.isEmpty) return const Err(AuthFailure());
    try {
      await _gateway.sendOtp(user.email, createUser: false);
    } on Object catch (err) {
      return Err(_map(err));
    }
    return const Ok(null);
  }

  @override
  Future<Result<void>> confirmIdentity(String code) async {
    final user = _gateway.currentUser;
    if (user == null || user.email.isEmpty) return const Err(AuthFailure());
    final clean = normalizeOtp(code);
    if (clean == null) {
      return const Err(ValidationFailure({'code': 'El código tiene 6 dígitos'}));
    }
    try {
      await _gateway.verifyOtp(user.email, clean);
    } on Object catch (err) {
      return Err(_map(err, invalidCode: true));
    }
    // The server answers with a new session: it must be of the same user.
    return _gateway.currentUser?.userId == user.userId
        ? const Ok(null)
        : const Err(AuthFailure());
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _gateway.signOut();
    } on Object catch (err) {
      // gotrue clears the local session before calling /logout, so offline
      // the user is already signed out: the failed revoke is not an error.
      if (!_isOffline(err)) return Err(_map(err));
    }
    _pendingEmail = null;
    _emit(const AuthState.local());
    return const Ok(null);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    try {
      await _gateway.callDeleteMyAccount();
    } on Object catch (err) {
      return Err(_map(err));
    }
    // Only after the RPC succeeded. The account is gone, so a failure to
    // clear the local session is not reported as a failed deletion.
    try {
      await _gateway.signOutLocal();
    } on Object {
      // The stale session is rejected on the next refresh.
    }
    _pendingEmail = null;
    _emit(const AuthState.local());
    return const Ok(null);
  }

  @override
  Stream<String> watchAccountGone() => _gone.stream;

  @override
  Future<void> signOutGoneAccount(String userId) async {
    // The report may be late: the SDK usually dropped the session already,
    // and someone else may have signed in meanwhile.
    final held = _gateway.currentUser;
    if (userId != (held == null ? _sessionUserId : held.userId)) return;
    // Both the dropped session and sync may report it; act once per account.
    if (_disposed || !_goneHandled.add(userId)) return;
    AppLogger.warning('auth: the account no longer exists on the server');
    if (held != null) {
      try {
        await _gateway.signOutLocal();
      } on Object {
        // The session is useless anyway; the local data is still deleted.
      }
      // Nobody signed in while the sign-out ran.
      if (_gateway.currentUser == null) {
        _pendingEmail = null;
        _emit(const AuthState.local());
      }
    }
    if (!_disposed) _gone.add(userId);
  }

  final Set<String> _goneHandled = {};

  static const _invalidCodes = {
    'otp_expired',
    'otp_disabled',
    'validation_failed',
    'invalid_credentials',
  };
  static const _invalidStatuses = {'400', '401', '403', '422'};

  Failure _map(Object err, {bool invalidCode = false, bool signIn = false}) {
    if (_isOffline(err)) return const NetworkFailure();
    if (_isServerError(err)) {
      return const AuthFailure('El servidor tuvo un problema. Inténtalo más tarde');
    }
    if (err is AuthException) {
      if (_isRateLimit(err)) return const RateLimitFailure();
      if (signIn && (err.code == 'otp_disabled' || err.message.toLowerCase().contains('signups not allowed'))) {
        return const AccountNotFoundFailure();
      }
      if (invalidCode &&
          (_invalidCodes.contains(err.code) || _invalidStatuses.contains(err.statusCode))) {
        return const AuthFailure('El código no es válido o venció');
      }
    }
    return const AuthFailure();
  }

  // gotrue throws AuthRetryableFetchException both when the request never got
  // an answer (no status code) and for any 5xx answer (with its status code).
  // Only the first one means "no connection".
  bool _isOffline(Object err) =>
      err is GatewayNetworkException ||
      (err is AuthRetryableFetchException && err.statusCode == null) ||
      err is TimeoutException;

  bool _isServerError(Object err) {
    if (err is! AuthException) return false;
    final status = int.tryParse(err.statusCode ?? '');
    return status != null && status >= 500;
  }

  bool _isRateLimit(AuthException e) =>
      e.statusCode == '429' || (e.code?.contains('rate_limit') ?? false);

  /// Releases the gateway subscription.
  Future<void> dispose() async {
    _disposed = true;
    await _sub?.cancel();
    await _ctrl.close();
    await _gone.close();
  }
}
