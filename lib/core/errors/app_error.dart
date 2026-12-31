/// Typed application errors surfaced across repository boundaries.
/// Never leak raw stack traces, SQL errors, or backend payloads to UI.
sealed class AppError implements Exception {
  const AppError(this.code, this.userKey);

  final String code;
  final String userKey;

  @override
  String toString() => 'AppError($code)';
}

final class ValidationAppError extends AppError {
  const ValidationAppError([String code = 'validation_failed'])
      : super(code, 'err_validation');
}

final class StorageAppError extends AppError {
  const StorageAppError([String code = 'storage_failed'])
      : super(code, 'err_storage');
}

final class NotFoundAppError extends AppError {
  const NotFoundAppError([String code = 'not_found'])
      : super(code, 'err_not_found');
}

final class ConsentRequiredAppError extends AppError {
  const ConsentRequiredAppError()
      : super('consent_required', 'err_consent_required');
}
