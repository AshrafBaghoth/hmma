import 'package:appwrite/appwrite.dart';
import 'package:equatable/equatable.dart';

/// Unified, domain-friendly failure hierarchy.
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'A server error occurred.']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Please check your connection.']);
}

class AuthenticationFailure extends Failure {
  const AuthenticationFailure([super.message = 'Authentication failed.']);
}

class AuthorizationFailure extends Failure {
  const AuthorizationFailure([super.message = 'You are not allowed to do that.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested item was not found.']);
}

class StorageFailure extends Failure {
  const StorageFailure([super.message = 'File operation failed.']);
}

class QuotaFailure extends Failure {
  const QuotaFailure([super.message = 'You have reached your usage limit.']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}

/// Converts Appwrite SDK exceptions into safe, user-facing failures without
/// leaking backend internals.
Failure mapAppwriteException(Object error) {
  if (error is AppwriteException) {
    final code = error.code;
    switch (code) {
      case 401:
        // Appwrite uses 401 both for a missing/expired session and for
        // permission violations. Only the former means the session expired.
        if (error.type == 'general_unauthorized_scope') {
          return const AuthenticationFailure(
            'Your session expired. Please sign in again.',
          );
        }
        return const AuthorizationFailure(
          'You do not have permission to do that.',
        );
      case 403:
        return const AuthorizationFailure();
      case 404:
        return const NotFoundFailure();
      case 409:
        final message = error.message;
        return ValidationFailure(
          message != null && message.isNotEmpty
              ? message
              : 'That already exists.',
        );
      case 429:
        return const QuotaFailure('Too many requests. Please try again shortly.');
      case 413:
        return const StorageFailure('The file is too large.');
      default:
        if (code != null && code >= 500) {
          return const ServerFailure();
        }
    }
    final message = error.message;
    if (message != null && message.isNotEmpty && code != null && code < 500) {
      return ServerFailure(message);
    }
    return const ServerFailure();
  }
  if (error is FormatException) {
    return const ValidationFailure('Invalid data format.');
  }
  return const UnknownFailure();
}
