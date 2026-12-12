import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/domain/repositories/cart_repository.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';

/// The cart, app-wide like the auth and wishlist cubits: the
/// buy bar, the cart tab and the nav badge read the same lines,
/// so adding anywhere updates everywhere at once.
///
/// Loading is lazy — nothing is fetched until the account signs
/// in (the badge) or the tab opens (the full list). Signing out
/// clears the cart; signing in as another account reloads it, so
/// one account's lines never leak into another's.
///
/// Quantity changes write first and update the lines on success;
/// a failed write leaves the lines untouched and reports the
/// failure to the caller, which shows it where the tap happened.
/// Removing a line drops it at once and puts it back if the
/// write fails, like the wishlist toggle.
///
/// The promo is re-validated whenever the lines change: a code
/// that was valid for a bigger subtotal can fall below its
/// minimum after a removal, and the cart must not keep showing
/// a discount the backend would reject at checkout.
class CartCubit extends Cubit<CartState> {
  new(this._repository, this._authCubit) : super(const CartState()) {
    _authSubscription = _authCubit.stream
        .map((state) => (state.status, state.user?.id))
        .listen(_onAuthChange);
    // The session may already be restored when this cubit is
    // created (app start with a saved session): the stream will
    // not replay it, so seed from the current state.
    if (_authCubit.state.isSignedIn) {
      _userId = _authCubit.state.user?.id;
      unawaited(ensureLoaded());
    }
  }

  final CartRepository _repository;
  final AuthCubit _authCubit;
  late final StreamSubscription<(AuthStatus, String?)> _authSubscription;

  /// Last auth change handled, so repeated identical states
  /// (profile loading, for example) do not reload anything.
  /// Done here instead of `Stream.distinct()`: cancelling a
  /// distinct() subscription on a bloc stream can hang in
  /// widget tests, where time is fake.
  (AuthStatus, String?)? _lastAuthChange;

  /// The account the lines in state belong to.
  String? _userId;

  bool _loaded = false;
  bool _loading = false;

  /// Loads the cart for the nav badge. A no-op when already
  /// loaded, loading, or signed out. A failure leaves the badge
  /// at zero; the full load on the tab surfaces failures properly.
  Future<void> ensureLoaded() async {
    if (_loaded || _loading || !_authCubit.state.isSignedIn) return;
    _loading = true;
    final result = await _repository.fetchCart();
    _loading = false;
    if (isClosed) return;
    result.fold(
      (_) {
        // Silent on purpose (see above); a later load retries.
      },
      (lines) {
        _loaded = true;
        emit(
          state.copyWith(
            lines: lines,
            status: lines.isEmpty ? CartStatus.empty : CartStatus.loaded,
          ),
        );
      },
    );
  }

  /// Loads (or reloads) the full cart for the tab.
  Future<void> load() async {
    if (!_authCubit.state.isSignedIn) {
      emit(
        state.copyWith(
          status: CartStatus.error,
          failure: const SessionExpiredFailure(),
        ),
      );
      return;
    }
    final hasLines = state.lines.isNotEmpty;
    emit(
      state.copyWith(
        status: hasLines ? state.status : CartStatus.loading,
        isRefreshing: hasLines,
        clearFailure: true,
      ),
    );
    final result = await _repository.fetchCart();
    if (isClosed) return;
    await result.fold(
      (failure) async => emit(
        state.copyWith(
          status: hasLines ? state.status : CartStatus.error,
          failure: failure,
          isRefreshing: false,
        ),
      ),
      (lines) async {
        _loaded = true;
        emit(
          state.copyWith(
            status: lines.isEmpty ? CartStatus.empty : CartStatus.loaded,
            lines: lines,
            isRefreshing: false,
            clearFailure: true,
          ),
        );
        await _revalidatePromo();
      },
    );
  }

  /// Pull-to-refresh: the same cart, fresh.
  Future<void> refresh() => load();

  /// Adds units of a product (or one of its variants) to the
  /// cart — one from the buy bar, or a removed line's whole
  /// quantity when its removal is undone. Returns null on
  /// success, or the failure so the caller can show it where
  /// the tap happened. A guest never reaches here: the buy bar
  /// sends guests to sign-in first.
  ///
  /// Adding stops at the stock on screen: the backend re-checks
  /// at order time, but the tap must not pretend a unit was
  /// added when the cart already holds every unit in stock.
  Future<Failure?> add(
    String productId, {
    String? variantId,
    int quantity = 1,
  }) async {
    if (!_authCubit.state.isSignedIn) {
      return const SessionExpiredFailure();
    }
    final existing = state.lineFor(productId, variantId);
    if (existing != null &&
        existing.quantity + quantity > existing.maxStock) {
      return const StockLimitFailure();
    }
    final result = await _repository.addToCart(
      productId,
      variantId: variantId,
      quantity: quantity,
    );
    if (isClosed) return null;
    return await result.fold((failure) => failure, (_) async {
      await load();
      return null;
    });
  }

  /// Sets a line's quantity, clamped to the stock on screen.
  /// Returns null on success, or the failure so the caller can
  /// show it where the tap happened. A quantity of zero removes
  /// the line.
  Future<Failure?> updateQuantity(String lineId, int quantity) async {
    if (state.isUpdating(lineId) || !_authCubit.state.isSignedIn) {
      return const SessionExpiredFailure();
    }
    final index = state.lines.indexWhere((line) => line.id == lineId);
    if (index < 0) return const NotFoundFailure();
    final line = state.lines[index];
    final clamped = quantity.clamp(1, line.maxStock);
    if (quantity > line.maxStock) {
      // The stepper already stops at stock; this only fires when
      // the stock on screen is stale, so say so and still apply
      // the most the cart can hold.
      await _applyQuantity(line, clamped);
      return const StockLimitFailure();
    }
    return await _applyQuantity(line, clamped);
  }

  Future<Failure?> _applyQuantity(CartLine line, int quantity) async {
    emit(
      state.copyWith(
        updatingIds: {...state.updatingIds, line.id},
      ),
    );
    final result = await _repository.updateQuantity(line.id, quantity);
    if (isClosed) return null;
    emit(
      state.copyWith(
        updatingIds: {
          for (final id in state.updatingIds)
            if (id != line.id) id,
        },
      ),
    );
    return await result.fold((failure) => failure, (_) async {
      final lines = [
        for (final other in state.lines)
          if (other.id == line.id)
            other.copyWith(quantity: quantity)
          else
            other,
      ];
      emit(
        state.copyWith(
          lines: lines,
          status: lines.isEmpty ? CartStatus.empty : CartStatus.loaded,
        ),
      );
      await _revalidatePromo();
      return null;
    });
  }

  /// Removes a line at once; a failed write puts it back
  /// exactly where it was, without another fetch.
  Future<Failure?> remove(String lineId) async {
    if (state.isUpdating(lineId) || !_authCubit.state.isSignedIn) {
      return const SessionExpiredFailure();
    }
    final index = state.lines.indexWhere((line) => line.id == lineId);
    if (index < 0) return const NotFoundFailure();
    final removed = state.lines[index];
    final lines = [
      for (final line in state.lines)
        if (line.id != lineId) line,
    ];
    emit(
      state.copyWith(
        lines: lines,
        status: lines.isEmpty ? CartStatus.empty : CartStatus.loaded,
        updatingIds: {...state.updatingIds, lineId},
      ),
    );
    final result = await _repository.removeFromCart(lineId);
    if (isClosed) return null;
    emit(
      state.copyWith(
        updatingIds: {
          for (final id in state.updatingIds)
            if (id != lineId) id,
        },
      ),
    );
    return await result.fold((failure) {
      final restored = [...state.lines];
      restored.insert(index.clamp(0, restored.length), removed);
      emit(
        state.copyWith(
          lines: restored,
          status: CartStatus.loaded,
        ),
      );
      return failure;
    }, (_) async {
      await _revalidatePromo();
      return null;
    });
  }

  /// Validates [code] against the current subtotal. An invalid
  /// code clears any applied promo and flags the error for the
  /// field; a valid one replaces it. An empty code clears the
  /// promo without a validation call.
  Future<void> applyPromo(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      emit(state.copyWith(clearPromo: true, promoError: false));
      return;
    }
    if (state.promoApplying || !_authCubit.state.isSignedIn) return;
    emit(state.copyWith(promoApplying: true, promoError: false));
    final result = await _repository.validatePromo(
      normalized,
      state.totals.subtotal,
    );
    if (isClosed) return;
    result.fold(
      (failure) {
        emit(
          state.copyWith(
            promoApplying: false,
            failure: failure,
          ),
        );
      },
      (validation) {
        if (validation.isValid) {
          emit(
            state.copyWith(
              promo: validation,
              promoError: false,
              promoApplying: false,
            ),
          );
        } else {
          emit(
            state.copyWith(
              clearPromo: true,
              promoError: true,
              promoApplying: false,
            ),
          );
        }
      },
    );
  }

  /// Drops the applied promo and its error, if any.
  void removePromo() {
    emit(state.copyWith(clearPromo: true, promoError: false));
  }

  /// Re-checks the applied promo against the current subtotal
  /// after the lines changed. A promo that no longer qualifies
  /// is dropped and the error flag raised, so the totals never
  /// show a discount the backend would reject.
  Future<void> _revalidatePromo() async {
    final promo = state.promo;
    if (promo == null || isClosed) return;
    final result = await _repository.validatePromo(
      promo.code,
      state.totals.subtotal,
    );
    if (isClosed) return;
    result.fold(
      (_) {
        // A validation failure is not a promo failure: keep the
        // applied code and let the next load re-check it.
      },
      (validation) {
        if (validation.isValid) {
          if (validation.discountAmount != promo.discountAmount) {
            emit(state.copyWith(promo: validation));
          }
        } else {
          emit(state.copyWith(clearPromo: true, promoError: true));
        }
      },
    );
  }

  void _onAuthChange((AuthStatus, String?) change) {
    if (isClosed) return;
    if (change == _lastAuthChange) return;
    _lastAuthChange = change;
    final (status, userId) = change;
    if (status == AuthStatus.signedIn) {
      if (userId == _userId && _loaded) return;
      _userId = userId;
      _loaded = false;
      _loading = false;
      // The tab was already open under another account: reload
      // it instead of showing the previous account's lines.
      if (state.status == CartStatus.loaded ||
          state.status == CartStatus.empty) {
        unawaited(load());
      } else {
        unawaited(ensureLoaded());
      }
      return;
    }
    if (status == AuthStatus.guest) {
      _userId = null;
      _loaded = false;
      _loading = false;
      emit(const CartState());
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription.cancel();
    await super.close();
  }
}
