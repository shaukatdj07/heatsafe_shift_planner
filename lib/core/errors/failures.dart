import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable implements Exception {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection.']);
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'The server returned an invalid response.']);
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'Local data could not be read or saved.']);
}

final class SyncFailure extends Failure {
  const SyncFailure([super.message = 'Synchronization failed. It will be retried.']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}
