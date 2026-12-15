import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:matjary/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// A data source that throws whatever the test hands it, so the
/// failure mapping is exercised without a live backend.
class _StubDataSource implements AuthRemoteDataSource {
  Object? error;
  AppUser? user;
  String? lastFullName;
  String? lastEmail;
  String? lastPhone;
  String? lastToken;

  Future<T> _maybeThrow<T>(T value) async {
    final currentError = error;
    // The stub rethrows whatever backend error the test set.
    // ignore: only_throw_errors
    if (currentError != null) throw currentError;
    return value;
  }

  @override
  AppUser? get currentUser => user;

  @override
  Stream<AuthChange> authStateChanges() => const Stream.empty();

  @override
  Future<SignUpOutcome> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    lastFullName = fullName;
    lastEmail = email;
    return _maybeThrow(SignUpOutcome.confirmationRequired);
  }

  @override
  Future<void> verifyEmailOtp({required String email, required String token}) {
    lastEmail = email;
    lastToken = token;
    return _maybeThrow(null);
  }

  @override
  Future<void> resendEmailOtp(String email) {
    lastEmail = email;
    return _maybeThrow(null);
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    lastEmail = email;
    return _maybeThrow(const AppUser(id: 'id', email: 'user@example.com'));
  }

  @override
  Future<void> signOut() => _maybeThrow(null);

  @override
  Future<void> requestPasswordReset(String email) => _maybeThrow(null);

  @override
  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) {
    lastEmail = email;
    lastToken = token;
    return _maybeThrow(null);
  }

  @override
  Future<void> updatePassword(String newPassword) => _maybeThrow(null);

  @override
  Future<UserProfile> fetchProfile(AppUser user) {
    return _maybeThrow(
      UserProfile(id: user.id, email: user.email, fullName: 'Name'),
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required AppUser user,
    required String fullName,
    String? phone,
  }) {
    lastFullName = fullName;
    lastPhone = phone;
    return _maybeThrow(
      UserProfile(
        id: user.id,
        email: user.email,
        fullName: fullName,
        phone: phone,
      ),
    );
  }
}

void main() {
  group('AuthRepositoryImpl failure mapping', () {
    late _StubDataSource dataSource;
    late AuthRepositoryImpl repository;

    setUp(() {
      dataSource = _StubDataSource();
      repository = AuthRepositoryImpl(dataSource);
    });

    Future<Failure?> signInFailure(Object error) async {
      dataSource.error = error;
      final result = await repository.signIn(
        email: 'user@example.com',
        password: 'secret1',
      );
      final failure = result.fold((failure) => failure, (_) => null);
      return failure;
    }

    test('maps auth error codes to typed failures', () async {
      final cases = <String, Failure>{
        'invalid_credentials': const InvalidCredentialsFailure(),
        'email_not_confirmed': const EmailNotConfirmedFailure(),
        'user_already_exists': const EmailAlreadyRegisteredFailure(),
        'email_exists': const EmailAlreadyRegisteredFailure(),
        'weak_password': const WeakPasswordFailure(),
        'otp_expired': const InvalidOtpFailure(),
        'over_request_rate_limit': const RateLimitFailure(),
        'over_email_send_rate_limit': const RateLimitFailure(),
        'session_not_found': const SessionExpiredFailure(),
      };
      for (final entry in cases.entries) {
        final failure = await signInFailure(
          supabase.AuthException('raw backend message', code: entry.key),
        );
        expect(failure, entry.value, reason: entry.key);
      }
    });

    test('maps a 429 without a code to rate limit', () async {
      final failure = await signInFailure(
        const supabase.AuthException('slow down', statusCode: '429'),
      );
      expect(failure, const RateLimitFailure());
    });

    test('falls back to the message for older responses', () async {
      final failure = await signInFailure(
        const supabase.AuthException('Invalid login credentials'),
      );
      expect(failure, const InvalidCredentialsFailure());
    });

    test('maps transport and database errors', () async {
      expect(
        await signInFailure(const SocketException('no route')),
        const NetworkFailure(),
      );
      expect(
        await signInFailure(
          const supabase.PostgrestException(message: 'boom', code: '42501'),
        ),
        const ServerFailure(),
      );
      expect(await signInFailure(StateError('bug')), const UnexpectedFailure());
    });

    test('trims names and emails before the backend call', () async {
      await repository.signUp(
        fullName: '  Yousef  ',
        email: '  user@example.com ',
        password: 'secret1',
      );
      expect(dataSource.lastFullName, 'Yousef');
      expect(dataSource.lastEmail, 'user@example.com');
    });

    test('an empty phone is saved as null, not an empty string', () async {
      dataSource.user = const AppUser(id: 'id', email: 'user@example.com');
      final result = await repository.updateProfile(
        fullName: ' Name ',
        phone: '  ',
      );
      expect(result.isRight(), isTrue);
      expect(dataSource.lastFullName, 'Name');
      expect(dataSource.lastPhone, isNull);
    });

    test('profile calls without a session report session expired', () async {
      final result = await repository.fetchProfile();
      expect(
        result.fold((failure) => failure, (_) => null),
        const SessionExpiredFailure(),
      );
    });
  });

  group('AuthRepositoryImpl without configuration', () {
    test('guest browsing state and configuration failures', () async {
      final repository = AuthRepositoryImpl(null);
      expect(repository.isConfigured, isFalse);
      expect(repository.currentUser, isNull);
      expect(await repository.authStateChanges().isEmpty, isTrue);

      final result = await repository.signIn(
        email: 'user@example.com',
        password: 'secret1',
      );
      expect(
        result.fold((failure) => failure, (_) => null),
        const ConfigurationFailure(),
      );
    });
  });
}
