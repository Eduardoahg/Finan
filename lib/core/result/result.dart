/// Outcome of an operation that can fail in an expected way.
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  /// Value if [Ok], otherwise null.
  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Expected failure with a message safe to show to the user.
///
/// Never put stack traces, SQL or sensitive data in [message].
sealed class Failure {
  const Failure(this.message);
  final String message;
}

/// Input rejected by domain validation. [fieldErrors] maps field → message.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.fieldErrors) : super('Revisa los datos marcados');
  final Map<String, String> fieldErrors;
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'No se encontró el registro']);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'No se pudo guardar. Inténtalo de nuevo']);
}

/// Not all the local data of an account could be deleted. [willRetry] says whether
/// the deletion was remembered, to be tried again at the next start.
final class LocalDeletionFailure extends Failure {
  const LocalDeletionFailure({required this.willRetry})
    : super('No se pudieron borrar todos los datos de este dispositivo');

  final bool willRetry;
}

/// No connection (or the request timed out).
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Sin conexión. Revisa tu internet e inténtalo de nuevo']);
}

/// Too many requests; the caller should wait before retrying.
final class RateLimitFailure extends Failure {
  const RateLimitFailure([
    super.message = 'Demasiados intentos. Espera un momento antes de reintentar',
  ]);
}

/// Sign-in requested for an email that has no account.
final class AccountNotFoundFailure extends Failure {
  const AccountNotFoundFailure([super.message = 'No encontramos una cuenta con ese correo']);
}

/// Authentication or account operation rejected by the server.
final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'No se pudo completar la operación. Inténtalo de nuevo']);
}

/// A new version of the app could not be read or installed.
final class UpdateFailure extends Failure {
  const UpdateFailure([super.message = 'No se pudo actualizar. Inténtalo de nuevo']);

  const UpdateFailure.rejected()
    : super('El sistema no aceptó la actualización. Descárgala e instálala a mano');
}

/// Why the text of an image could not be read.
enum ImageTextError { tooLarge, unreadable, noText, noOcrLanguage, needsConnection }

/// The text of an image could not be read. [reason] picks the message to show.
final class ImageTextFailure extends Failure {
  const ImageTextFailure(this.reason) : super('No se pudo leer el texto de la imagen');

  final ImageTextError reason;
}
