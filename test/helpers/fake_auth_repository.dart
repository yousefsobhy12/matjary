import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';

/// In-memory auth, so cubit and widget tests drive the real screens
/// without a live backend. Tests set the starting user/profile and
/// the failure or sign-up outcome they want to exercise.
class FakeAuthRepository implements AuthRepository {
  new({this.configured = true, this._user, this._profile});

  static const demoUser = AppUser(
    id: 'demo-id',
    email: 'demo@matjary.app',
    fullName: 'Demo Customer',
  );

  static const demoProfile = UserProfile(
    id: 'demo-id',
    email: 'demo@matjary.app',
    fullName: 'Demo Customer',
    phone: '01000000000',
  );

  final bool configured;
  AppUser? _user;
  UserProfile? _profile;

  /// When set, every action fails with this failure.
  Failure? failure;

  /// What sign-up returns on success.
  SignUpOutcome signUpOutcome = SignUpOutcome.confirmationRequired;

  int signInCalls = 0;
  int signOutCalls = 0;
  int resetCalls = 0;
  int profileFetchCalls = 0;
  String? lastSignInEmail;
  String? lastResetEmail;
  String? lastUpdatedPassword;

  final StreamController<AuthChange> _changes =
      StreamController<AuthChange>.broadcast();

  @override
  bool get isConfigured => configured;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AuthChange> authStateChanges() async* {
    yield AuthChange(AuthChangeKind.initial, _user);
    yield* _changes.stream;
  }

  /// Pushes a session change, as a deep link or another tab would.
  void emit(AuthChange change) {
    _user = change.user;
    _changes.add(change);
  }

  Either<Failure, T> _result<T>(T value) {
    final currentFailure = failure;
    if (!configured) return const Left(ConfigurationFailure());
    if (currentFailure != null) return Left(currentFailure);
    return Right(value);
  }

  @override
  Future<Either<Failure, SignUpOutcome>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (signUpOutcome == SignUpOutcome.signedIn && failure == null) {
      _user = AppUser(id: 'new-id', email: email, fullName: fullName);
      _profile = UserProfile(id: 'new-id', email: email, fullName: fullName);
      _changes.add(AuthChange(AuthChangeKind.signedIn, _user));
    }
    return _result(signUpOutcome);
  }

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    lastSignInEmail = email;
    final result = _result(demoUser);
    if (result.isRight()) {
      _user = demoUser;
      _profile ??= demoProfile;
      _changes.add(const AuthChange(AuthChangeKind.signedIn, demoUser));
    }
    return result;
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    signOutCalls++;
    final result = _result(unit);
    if (result.isRight()) {
      _user = null;
      _changes.add(const AuthChange(AuthChangeKind.signedOut, null));
    }
    return result;
  }

  @override
  Future<Either<Failure, Unit>> requestPasswordReset(String email) async {
    resetCalls++;
    lastResetEmail = email;
    return _result(unit);
  }

  @override
  Future<Either<Failure, Unit>> updatePassword(String newPassword) async {
    lastUpdatedPassword = newPassword;
    return _result(unit);
  }

  @override
  Future<Either<Failure, UserProfile>> fetchProfile() async {
    profileFetchCalls++;
    final profile = _profile;
    if (profile == null) return const Left(ServerFailure());
    return _result(profile);
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile({
    required String fullName,
    String? phone,
  }) async {
    final updated = UserProfile(
      id: _user?.id ?? 'demo-id',
      email: _user?.email ?? demoUser.email,
      fullName: fullName,
      phone: phone,
    );
    final result = _result(updated);
    if (result.isRight()) _profile = updated;
    return result;
  }
}
