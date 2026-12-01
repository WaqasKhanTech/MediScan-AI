/// Base exception class for predictable error handling across MediScan AI.
class AppException implements Exception {
  final String message;
  final String? code;
  final Object? cause;

  const AppException(
    this.message, {
    this.code,
    this.cause,
  });

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

/// Thrown when a local SQLite database operation fails.
class LocalDatabaseException extends AppException {
  const LocalDatabaseException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Thrown when a validation check on input or model data fails.
class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Thrown when a backend API or network request fails.
class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.code,
    super.cause,
  });
}
