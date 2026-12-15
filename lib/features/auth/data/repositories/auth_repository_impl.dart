import 'dart:async';
import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [AuthRepository] over an [AuthRemoteDataSource], mapping every
/// backend error to a typed [Failure].
///
/// A `null` data source means the app was run without its Supabase
/// defines: guest browsing works and account actions report
/// [ConfigurationFailure] instead of crashing.
class AuthRepositoryImpl implements AuthRepository {
  new(this._dataSource);

  final AuthRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  AppUser? get currentUser => _dataSource?.currentUser;

  @override
  Stream<AuthChange> authStateChanges() =>
      _dataSource?.authStateChanges() ?? const Stream.empty();

  @override
  Future<Either<Failure, SignUpOutcome>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _guard(
      (dataSource) => dataSource.signUp(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> verifyEmailOtp({
    required String email,
    required String token,
  }) {
    return _guard((dataSource) async {
      await dataSource.verifyEmailOtp(email: email.trim(), token: token.trim());
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> resendEmailOtp(String email) {
    return _guard((dataSource) async {
      await dataSource.resendEmailOtp(email.trim());
      return unit;
    });
  }

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) {
    return _guard(
      (dataSource) =>
          dataSource.signIn(email: email.trim(), password: password),
    );
  }

  @override
  Future<Either<Failure, Unit>> signOut() {
    return _guard((dataSource) async {
      await dataSource.signOut();
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> requestPasswordReset(String email) {
    return _guard((dataSource) async {
      await dataSource.requestPasswordReset(email.trim());
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> verifyRecoveryOtp({
    required String email,
    required String token,
  }) {
    return _guard((dataSource) async {
      await dataSource.verifyRecoveryOtp(
        email: email.trim(),
        token: token.trim(),
      );
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> updatePassword(String newPassword) {
    return _guard((dataSource) async {
      await dataSource.updatePassword(newPassword);
      return unit;
    });
  }

  @override
  Future<Either<Failure, UserProfile>> fetchProfile() {
    return _guard((dataSource) {
      final user = dataSource.currentUser;
      if (user == null) throw const _NoSessionException();
      return dataSource.fetchProfile(user);
    });
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile({
    required String fullName,
    String? phone,
  }) {
    return _guard((dataSource) {
      final user = dataSource.currentUser;
      if (user == null) throw const _NoSessionException();
      final trimmedPhone = phone?.trim();
      return dataSource.updateProfile(
        user: user,
        fullName: fullName.trim(),
        phone: trimmedPhone == null || trimmedPhone.isEmpty
            ? null
            : trimmedPhone,
      );
    });
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(AuthRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on Object catch (error) {
      return Left(mapAuthError(error));
    }
  }
}

class _NoSessionException implements Exception {
  const new();
}

/// Translates a backend error into the failure the UI can explain.
///
/// Supabase Auth error codes are the primary signal; the message is
/// only a fallback for older responses without a code. Anything
/// unrecognized becomes [UnexpectedFailure] — the raw message is never
/// shown to the user.
Failure mapAuthError(Object error) {
  if (error is _NoSessionException) return const SessionExpiredFailure();
  if (error is SocketException || error is TimeoutException) {
    return const NetworkFailure();
  }
  if (error is supabase.PostgrestException) {
    return const ServerFailure();
  }
  if (error is supabase.AuthException) {
    final code = error.code ?? '';
    final message = error.message.toLowerCase();
    return switch (code) {
      'invalid_credentials' => const InvalidCredentialsFailure(),
      'email_not_confirmed' => const EmailNotConfirmedFailure(),
      'user_already_exists' ||
      'email_exists' => const EmailAlreadyRegisteredFailure(),
      'weak_password' || 'same_password' => const WeakPasswordFailure(),
      'otp_expired' || 'invalid_otp' => const InvalidOtpFailure(),
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' ||
      'over_sms_send_rate_limit' => const RateLimitFailure(),
      'session_not_found' ||
      'refresh_token_not_found' ||
      'refresh_token_already_used' => const SessionExpiredFailure(),
      _ when error.statusCode == '429' => const RateLimitFailure(),
      _ when message.contains('invalid login credentials') =>
        const InvalidCredentialsFailure(),
      _ when message.contains('email not confirmed') =>
        const EmailNotConfirmedFailure(),
      _
          when message.contains('otp') &&
              (message.contains('expired') || message.contains('invalid')) =>
        const InvalidOtpFailure(),
      _
          when message.contains('token has expired') ||
              message.contains('invalid token') =>
        const InvalidOtpFailure(),
      _
          when message.contains('already registered') ||
              message.contains('already exists') =>
        const EmailAlreadyRegisteredFailure(),
      _
          when message.contains('password') &&
              (message.contains('weak') ||
                  message.contains('at least') ||
                  message.contains('should be')) =>
        const WeakPasswordFailure(),
      _
          when message.contains('socketexception') ||
              message.contains('failed host lookup') ||
              message.contains('connection') ||
              message.contains('network') =>
        const NetworkFailure(),
      _ => const UnexpectedFailure(),
    };
  }
  // Transport failures from the HTTP layer surface as generic
  // exceptions whose type name is the only stable signal.
  final typeName = error.runtimeType.toString();
  if (typeName == 'ClientException' || typeName == '_ClientSocketException') {
    return const NetworkFailure();
  }
  return const UnexpectedFailure();
}
