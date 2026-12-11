import 'package:equatable/equatable.dart';

/// Base type for every expected failure in the app.
///
/// Repositories return `Either<Failure, T>` instead of throwing, and the
/// UI maps each failure to a localized message. Raw backend errors
/// never reach the UI.
sealed class Failure extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Something went wrong that has no more specific failure type yet.
final class UnexpectedFailure extends Failure {
  const new();
}

/// The backend rejected the request (server or database error).
final class ServerFailure extends Failure {
  const new();
}

/// The device could not reach the backend.
final class NetworkFailure extends Failure {
  const new();
}

/// The app was built/run without its Supabase `--dart-define` values,
/// so account features cannot work. Guest browsing still does.
final class ConfigurationFailure extends Failure {
  const new();
}

/// Wrong email or password. Deliberately does not say which one.
final class InvalidCredentialsFailure extends Failure {
  const new();
}

/// The account exists but its email address is not confirmed yet.
final class EmailNotConfirmedFailure extends Failure {
  const new();
}

/// Sign-up with an email that already has an account.
final class EmailAlreadyRegisteredFailure extends Failure {
  const new();
}

/// The password does not meet the backend password policy.
final class WeakPasswordFailure extends Failure {
  const new();
}

/// Too many attempts; the backend asks the user to wait.
final class RateLimitFailure extends Failure {
  const new();
}

/// The thing asked for does not exist, or is no longer active
/// (a product removed from the store, for example).
final class NotFoundFailure extends Failure {
  const new();
}

/// The session is missing or expired; signing in again is required.
final class SessionExpiredFailure extends Failure {
  const new();
}

/// The cart already holds every unit in stock, so no more can be
/// added. The backend re-checks stock at order time.
final class StockLimitFailure extends Failure {
  const new();
}
