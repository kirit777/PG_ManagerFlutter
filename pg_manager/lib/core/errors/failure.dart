import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure({required this.message, this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code});
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'Unable to connect. Check your internet connection.',
    super.code = 'network-error',
  });
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure({required super.message, super.code});
}

final class StorageFailure extends Failure {
  const StorageFailure({required super.message, super.code});
}

final class PermissionFailure extends Failure {
  const PermissionFailure({
    super.message = 'You do not have permission to perform this action.',
    super.code = 'permission-denied',
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code});
}

final class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    super.message = 'Something went wrong. Please try again.',
    super.code = 'unexpected-error',
  });
}