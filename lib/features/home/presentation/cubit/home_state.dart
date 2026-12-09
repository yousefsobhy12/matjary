import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/home/domain/entities/home_content.dart';

/// The four home states: loading, content, empty and error. Empty
/// is its own state (the store loaded fine, it just has nothing
/// yet), not an error.
enum HomeStatus { loading, loaded, empty, error }

class HomeState extends Equatable {
  const new({
    this.status = HomeStatus.loading,
    this.content,
    this.failure,
    this.isRefreshing = false,
  });

  final HomeStatus status;

  /// The loaded sections. Kept during a refresh, and after a failed
  /// refresh, so the store never blanks out under the user.
  final HomeContent? content;

  /// The last load failure: shown as the error state on first load,
  /// or as a transient message when a refresh fails over content.
  final Failure? failure;

  final bool isRefreshing;

  HomeState copyWith({
    HomeStatus? status,
    HomeContent? content,
    Failure? failure,
    bool? isRefreshing,
    bool clearFailure = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      content: content ?? this.content,
      failure: clearFailure ? null : failure ?? this.failure,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [status, content, failure, isRefreshing];
}
