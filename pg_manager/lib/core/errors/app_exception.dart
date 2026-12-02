sealed class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

final class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}

final class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No internet connection available.',
  ]) : super(code: 'network-unavailable');
}

final class DatabaseException extends AppException {
  const DatabaseException(super.message, {super.code});
}

final class StorageException extends AppException {
  const StorageException(super.message, {super.code});
}

final class PermissionDeniedException extends AppException {
  const PermissionDeniedException([
    super.message = 'Access denied for your account role.',
  ]) : super(code: 'permission-denied');
}

final class ValidationException extends AppException {
  const ValidationException(super.message, {super.code});
}

final class CacheException extends AppException {
  const CacheException(super.message, {super.code});
}