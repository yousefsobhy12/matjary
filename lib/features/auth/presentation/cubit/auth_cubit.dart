import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';

/// The session, for the whole app: who is signed in, their profile,
/// and the auth actions the screens call.
///
/// It lives above the router, so route guards and every tab read the
/// same state. Session restore comes from the repository stream
/// (Supabase persists the session on the device).
class AuthCubit extends Cubit<AuthState> {
  new(this._repository)
    : super(
        AuthState(
          status: _repository.isConfigured
              ? AuthStatus.unknown
              : AuthStatus.guest,
          user: _repository.currentUser,
        ),
      ) {
    _subscription = _repository.authStateChanges().listen(
      _onAuthChange,
      // A broken stream must not take the app down; the last known
      // state stays and actions still report their own failures.
      onError: (Object _) {},
    );
    final user = _repository.currentUser;
    if (user != null) {
      emit(state.copyWith(status: AuthStatus.signedIn));
      unawaited(loadProfile());
    }
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthChange> _subscription;

  /// The user a profile load is already running for, so the stream and
  /// an action finishing together do not fetch twice.
  String? _profileLoadingFor;

  /// Sign-up/OTP verification can briefly create a session, but the
  /// requested flow lands on sign-in, so session events are held
  /// until that session is signed out again.
  bool _holdGuestForSignInFlow = false;

  /// The recovery code was verified, so a recovery session exists
  /// even though the visible state stays guest. If saving the new
  /// password fails (weak/same password), a retry must not ask for
  /// the already-consumed code again.
  bool _recoveryCodeVerified = false;

  void _onAuthChange(AuthChange change) {
    if (isClosed) return;
    switch (change.kind) {
      case AuthChangeKind.signedOut:
        _profileLoadingFor = null;
        emit(
          state.copyWith(
            status: AuthStatus.guest,
            profileStatus: ProfileStatus.idle,
            clearUser: true,
            clearProfile: true,
          ),
        );
      case AuthChangeKind.passwordRecovery:
        if (_holdGuestForSignInFlow) return;
        emit(
          state.copyWith(
            status: AuthStatus.passwordRecovery,
            user: change.user,
          ),
        );
      case AuthChangeKind.initial:
      case AuthChangeKind.signedIn:
      case AuthChangeKind.userUpdated:
        if (_holdGuestForSignInFlow && change.user != null) return;
        final user = change.user;
        if (user == null) {
          // Only the initial event may declare a guest; a later null
          // user without a signedOut event is not a sign-out.
          if (change.kind == AuthChangeKind.initial &&
              state.status == AuthStatus.unknown) {
            emit(state.copyWith(status: AuthStatus.guest));
          }
          return;
        }
        final sameUser = state.user?.id == user.id;
        emit(
          state.copyWith(
            // A recovery session stays in recovery until the new
            // password is saved, even if a token refresh lands.
            status: state.status == AuthStatus.passwordRecovery
                ? AuthStatus.passwordRecovery
                : AuthStatus.signedIn,
            user: user,
            clearProfile: !sameUser,
            profileStatus: sameUser ? state.profileStatus : ProfileStatus.idle,
          ),
        );
        if (!sameUser || state.profile == null) unawaited(loadProfile());
    }
  }

  Future<void> signIn({required String email, required String password}) {
    return _submit(() async {
      final result = await _repository.signIn(email: email, password: password);
      result.fold((failure) => emit(state.copyWith(failure: failure)), (user) {
        emit(state.copyWith(status: AuthStatus.signedIn, user: user));
        unawaited(loadProfile());
      });
    });
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _submit(() async {
      _holdGuestForSignInFlow = true;
      try {
        final result = await _repository.signUp(
          fullName: fullName,
          email: email,
          password: password,
        );
        await result.fold(
          (failure) async => emit(state.copyWith(failure: failure)),
          (outcome) async {
            switch (outcome) {
              case SignUpOutcome.confirmationRequired:
                emit(
                  state.copyWith(
                    status: AuthStatus.guest,
                    notice: AuthNotice.confirmationRequired,
                    pendingConfirmationEmail: email.trim(),
                    clearUser: true,
                    clearProfile: true,
                  ),
                );
              case SignUpOutcome.signedIn:
                // Confirmation is off on the backend, so there is no
                // OTP to enter. Sign the fresh session out and land
                // on sign-in, without pretending a code was sent.
                await _repository.signOut();
                emit(
                  state.copyWith(
                    status: AuthStatus.guest,
                    notice: AuthNotice.accountReady,
                    clearUser: true,
                    clearProfile: true,
                    clearPendingConfirmationEmail: true,
                  ),
                );
            }
          },
        );
      } finally {
        _holdGuestForSignInFlow = false;
      }
    });
  }

  Future<void> verifyEmailOtp({required String email, required String token}) {
    return _submit(() async {
      _holdGuestForSignInFlow = true;
      try {
        final result = await _repository.verifyEmailOtp(
          email: email,
          token: token,
        );
        await result.fold(
          (failure) async => emit(state.copyWith(failure: failure)),
          (_) async {
            // Verification creates a session; sign it out so the
            // user signs in explicitly, as requested.
            await _repository.signOut();
            emit(
              state.copyWith(
                status: AuthStatus.guest,
                notice: AuthNotice.emailVerified,
                clearUser: true,
                clearProfile: true,
                clearPendingConfirmationEmail: true,
              ),
            );
          },
        );
      } finally {
        _holdGuestForSignInFlow = false;
      }
    });
  }

  Future<void> resendEmailOtp(String email) {
    return _submit(() async {
      final result = await _repository.resendEmailOtp(email);
      result.fold(
        (failure) => emit(state.copyWith(failure: failure)),
        (_) => emit(state.copyWith(notice: AuthNotice.otpResent)),
      );
    });
  }

  Future<void> signOut() {
    return _submit(() async {
      final result = await _repository.signOut();
      result.fold((failure) => emit(state.copyWith(failure: failure)), (_) {
        _profileLoadingFor = null;
        emit(
          state.copyWith(
            status: AuthStatus.guest,
            profileStatus: ProfileStatus.idle,
            clearUser: true,
            clearProfile: true,
          ),
        );
      });
    });
  }

  Future<void> requestPasswordReset(String email) {
    return _submit(() async {
      _recoveryCodeVerified = false;
      final result = await _repository.requestPasswordReset(email);
      result.fold(
        (failure) => emit(state.copyWith(failure: failure)),
        (_) => emit(state.copyWith(notice: AuthNotice.passwordResetEmailSent)),
      );
    });
  }

  /// Verifies the emailed recovery code, sets the new password, then
  /// signs the recovery session out so the user signs in explicitly
  /// with the new password (same landing as email confirmation).
  Future<void> resetPasswordWithOtp({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _submit(() async {
      _holdGuestForSignInFlow = true;
      try {
        if (!_recoveryCodeVerified) {
          final verified = await _repository.verifyRecoveryOtp(
            email: email,
            token: token,
          );
          final failure = verified.fold((failure) => failure, (_) => null);
          if (failure != null) {
            emit(state.copyWith(failure: failure));
            return;
          }
          _recoveryCodeVerified = true;
        }
        final result = await _repository.updatePassword(newPassword);
        await result.fold(
          (failure) async => emit(state.copyWith(failure: failure)),
          (_) async {
            _recoveryCodeVerified = false;
            await _repository.signOut();
            emit(
              state.copyWith(
                status: AuthStatus.guest,
                notice: AuthNotice.passwordUpdated,
                clearUser: true,
                clearProfile: true,
              ),
            );
          },
        );
      } finally {
        _holdGuestForSignInFlow = false;
      }
    });
  }

  /// Leaves an unfinished reset: drops the recovery session (if the
  /// code was already verified) so it cannot linger signed in.
  Future<void> cancelPasswordReset() async {
    if (!_recoveryCodeVerified) return;
    _recoveryCodeVerified = false;
    await _repository.signOut();
  }

  /// Loads (or reloads) the profile row. Safe to call repeatedly;
  /// a load already running for the same user is not duplicated.
  Future<void> loadProfile() async {
    final user = state.user;
    if (user == null || _profileLoadingFor == user.id) return;
    _profileLoadingFor = user.id;
    emit(state.copyWith(profileStatus: ProfileStatus.loading));
    final result = await _repository.fetchProfile();
    if (_profileLoadingFor == user.id) _profileLoadingFor = null;
    if (isClosed || state.user?.id != user.id) return;
    result.fold(
      (_) => emit(state.copyWith(profileStatus: ProfileStatus.error)),
      (profile) => emit(
        state.copyWith(profile: profile, profileStatus: ProfileStatus.loaded),
      ),
    );
  }

  Future<void> updateProfile({required String fullName, String? phone}) async {
    if (state.isSavingProfile) return;
    emit(
      state.copyWith(
        isSavingProfile: true,
        clearFailure: true,
        clearNotice: true,
      ),
    );
    final result = await _repository.updateProfile(
      fullName: fullName,
      phone: phone,
    );
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(isSavingProfile: false, failure: failure)),
      (profile) => emit(
        state.copyWith(
          isSavingProfile: false,
          profile: profile,
          profileStatus: ProfileStatus.loaded,
          notice: AuthNotice.profileSaved,
        ),
      ),
    );
  }

  /// Drops the last banner when a screen opens, so an old error does
  /// not greet the user on a different form.
  void clearFeedback() {
    if (state.failure == null && state.notice == null) return;
    emit(state.copyWith(clearFailure: true, clearNotice: true));
  }

  Future<void> _submit(Future<void> Function() action) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(isSubmitting: true, clearFailure: true, clearNotice: true),
    );
    try {
      await action();
    } on Object {
      // Repositories return failures instead of throwing; this is a
      // last-resort guard so a bug cannot wedge the form disabled.
      if (!isClosed) emit(state.copyWith(failure: const UnexpectedFailure()));
    } finally {
      if (!isClosed) emit(state.copyWith(isSubmitting: false));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
