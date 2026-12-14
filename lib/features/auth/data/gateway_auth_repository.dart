import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import '../../../core/result/result.dart';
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
    }
  }

  final AuthGateway _gateway;

  // Pending-code state lives here; the gateway only knows the session.
  String? _pendingEmail;
  AuthState _last = const AuthState.local();
  final StreamController<AuthState> _ctrl = StreamController<AuthState>.broadcast();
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
        } else {
          _pendingEmail = null;
          _emit(AuthState.signedIn(email: u.email, userId: u.userId));
        }
      },
      onError: (Object _) {
        // Keep the last known state; a broken stream must not crash the app.
      },
    );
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
  }
}
