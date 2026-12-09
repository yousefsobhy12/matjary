import 'package:equatable/equatable.dart';

/// Base type for every expected failure in the app.
///
/// Repositories return `Either<Failure, T>` instead of throwing, and the
/// UI maps each failure to a localized message.
sealed class Failure extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Something went wrong that has no more specific failure type yet.
final class UnexpectedFailure extends Failure {
  const new();
}
