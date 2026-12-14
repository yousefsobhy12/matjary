import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/wishlist/domain/repositories/wishlist_repository.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_state.dart';

/// The wishlist, app-wide like the auth and catalog cubits: the
/// hearts on home, catalog and product cards read the same saved
/// ids the wishlist tab shows, so a save anywhere updates
/// everywhere at once.
///
/// Loading is lazy — nothing is fetched until the account signs
/// in (ids, for the hearts) or the tab opens (the full list).
/// Signing out clears the saved state; signing in as another
/// account reloads it, so one account's hearts never leak into
/// another's.
///
/// Toggles are optimistic: the heart fills at once and the write
/// follows. A failed write rolls the heart back and reports the
/// failure to the caller, which shows it where the tap happened
/// (a global banner would fire once per visible heart).
class WishlistCubit extends Cubit<WishlistState> {
  new(this._repository, this._authCubit) : super(const WishlistState()) {
    _authSubscription = _authCubit.stream
        .map((state) => (state.status, state.user?.id))
        .listen(_onAuthChange);
    // The session may already be restored when this cubit is
    // created (app start with a saved session): the stream will
    // not replay it, so seed from the current state.
    if (_authCubit.state.isSignedIn) {
      _userId = _authCubit.state.user?.id;
      unawaited(ensureIdsLoaded());
    }
  }

  final WishlistRepository _repository;
  final AuthCubit _authCubit;
  late final StreamSubscription<(AuthStatus, String?)> _authSubscription;

  /// Last auth change handled, so repeated identical states
  /// (profile loading, for example) do not reload anything.
  /// Done here instead of `Stream.distinct()`: cancelling a
  /// distinct() subscription on a bloc stream can hang in
  /// widget tests, where time is fake.
  (AuthStatus, String?)? _lastAuthChange;

  /// The account the ids (and products) in state belong to.
  String? _userId;

  bool _idsLoaded = false;
  bool _idsLoading = false;

  /// Loads the saved ids for the hearts. A no-op when already
  /// loaded, loading, or signed out. An ids failure leaves the
  /// hearts unfilled instead of erroring the screen; the full
  /// list load on the tab surfaces failures properly.
  Future<void> ensureIdsLoaded() async {
    if (_idsLoaded || _idsLoading || !_authCubit.state.isSignedIn) return;
    _idsLoading = true;
    final result = await _repository.fetchSavedProductIds();
    _idsLoading = false;
    if (isClosed) return;
    result.fold(
      (_) {
        // Silent on purpose (see above); a later load retries.
      },
      (ids) {
        _idsLoaded = true;
        emit(state.copyWith(savedIds: ids));
      },
    );
  }

  /// Loads (or reloads) the full saved list for the tab.
  Future<void> load() async {
    if (!_authCubit.state.isSignedIn) {
      emit(
        state.copyWith(
          status: WishlistStatus.error,
          failure: const SessionExpiredFailure(),
        ),
      );
      return;
    }
    final hasProducts = state.products.isNotEmpty;
    emit(
      state.copyWith(
        status: hasProducts ? state.status : WishlistStatus.loading,
        isRefreshing: hasProducts,
        clearFailure: true,
      ),
    );
    final result = await _repository.fetchSavedProducts();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: hasProducts ? state.status : WishlistStatus.error,
          failure: failure,
          isRefreshing: false,
        ),
      ),
      (products) {
        _idsLoaded = true;
        emit(
          state.copyWith(
            status: products.isEmpty
                ? WishlistStatus.empty
                : WishlistStatus.loaded,
            products: products,
            savedIds: {for (final product in products) product.id},
            isRefreshing: false,
            clearFailure: true,
          ),
        );
      },
    );
  }

  /// Pull-to-refresh: the same list, fresh.
  Future<void> refresh() => load();

  /// Saves or removes [productId], optimistically. Returns null
  /// on success, or the failure so the caller can show it where
  /// the tap happened. A guest never reaches here: the heart
  /// button sends guests to sign-in first.
  Future<Failure?> toggle(String productId) async {
    if (state.isToggling(productId) || !_authCubit.state.isSignedIn) {
      return const SessionExpiredFailure();
    }
    final wasSaved = state.isSaved(productId);
    final savedIds = {...state.savedIds};
    if (wasSaved) {
      savedIds.remove(productId);
    } else {
      savedIds.add(productId);
    }
    // Removing drops the card from the tab at once; saving
    // refreshes the tab's list after the write succeeds, so a
    // product saved elsewhere shows up without a reload. Keep
    // the dropped card around so a failed write can put it back
    // exactly where it was, without another fetch.
    final removedIndex = state.products.indexWhere(
      (product) => product.id == productId,
    );
    final removedProduct = removedIndex >= 0
        ? state.products[removedIndex]
        : null;
    final products = wasSaved
        ? [
            for (final product in state.products)
              if (product.id != productId) product,
          ]
        : state.products;
    emit(
      state.copyWith(
        savedIds: savedIds,
        products: products,
        status: products.isEmpty && state.status == WishlistStatus.loaded
            ? WishlistStatus.empty
            : state.status,
        togglingIds: {...state.togglingIds, productId},
      ),
    );

    final result = wasSaved
        ? await _repository.removeFromWishlist(productId)
        : await _repository.addToWishlist(productId);
    if (isClosed) return null;
    emit(
      state.copyWith(
        togglingIds: {
          for (final id in state.togglingIds)
            if (id != productId) id,
        },
      ),
    );
    final toggleFailure = result.fold(
      (failure) {
        // Roll the optimistic change back: the heart and the tab
        // must show what the backend actually has.
        final rolledBackIds = {...state.savedIds};
        if (wasSaved) {
          rolledBackIds.add(productId);
        } else {
          rolledBackIds.remove(productId);
        }
        if (wasSaved && removedProduct != null) {
          final restored = [...state.products];
          restored.insert(
            removedIndex.clamp(0, restored.length),
            removedProduct,
          );
          emit(
            state.copyWith(
              savedIds: rolledBackIds,
              products: restored,
              status: WishlistStatus.loaded,
            ),
          );
        } else {
          emit(state.copyWith(savedIds: rolledBackIds));
        }
        return failure;
      },
      (_) {
        // A save from home, catalog or details must show up in
        // the tab without a hot reload: the tab only refreshes on
        // its own load, and the optimistic toggle touches the ids
        // but not the product list. A removal needs no reload —
        // the card is already dropped above.
        if (!wasSaved &&
            (state.status == WishlistStatus.loaded ||
                state.status == WishlistStatus.empty)) {
          unawaited(load());
        }
        return null;
      },
    );
    return toggleFailure;
  }

  void _onAuthChange((AuthStatus, String?) change) {
    if (isClosed) return;
    if (change == _lastAuthChange) return;
    _lastAuthChange = change;
    final (status, userId) = change;
    if (status == AuthStatus.signedIn) {
      if (userId == _userId && _idsLoaded) return;
      _userId = userId;
      _idsLoaded = false;
      _idsLoading = false;
      // The tab was already open under another account: reload
      // it instead of showing the previous account's products.
      if (state.status == WishlistStatus.loaded ||
          state.status == WishlistStatus.empty) {
        unawaited(load());
      } else {
        unawaited(ensureIdsLoaded());
      }
      return;
    }
    if (status == AuthStatus.guest) {
      _userId = null;
      _idsLoaded = false;
      _idsLoading = false;
      emit(const WishlistState());
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription.cancel();
    await super.close();
  }
}
