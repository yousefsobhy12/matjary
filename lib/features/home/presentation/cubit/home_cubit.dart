import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/features/home/domain/usecases/get_home_content.dart';
import 'package:matjary/features/home/presentation/cubit/home_state.dart';

/// The home screen's sections, loaded as one unit through
/// [GetHomeContent]: categories, featured products and new
/// arrivals from the real catalog, for guests and signed-in users
/// alike.
class HomeCubit extends Cubit<HomeState> {
  new(this._getHomeContent) : super(const HomeState());

  final GetHomeContent _getHomeContent;

  bool _isLoading = false;

  /// Loads (or reloads) the home content. With [refresh] over
  /// already-loaded content the sections stay on screen while the
  /// new data arrives, and a failure keeps them instead of
  /// replacing the store with an error page.
  Future<void> load({bool refresh = false}) async {
    if (_isLoading || isClosed) return;
    _isLoading = true;
    final hasContent = state.content != null;
    emit(
      state.copyWith(
        status: refresh && hasContent ? state.status : HomeStatus.loading,
        isRefreshing: refresh && hasContent,
        clearFailure: true,
      ),
    );

    final result = await _getHomeContent();
    _isLoading = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: hasContent ? state.status : HomeStatus.error,
          failure: failure,
          isRefreshing: false,
        ),
      ),
      (content) => emit(
        HomeState(
          status: content.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
          content: content,
        ),
      ),
    );
  }
}
