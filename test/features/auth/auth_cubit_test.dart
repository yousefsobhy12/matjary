import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/demo_account.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';

import '../../helpers/fake_auth_repository.dart';

void main() {
  group('AuthCubit', () {
    late FakeAuthRepository repository;
    late AuthCubit cubit;

    tearDown(() => cubit.close());

    Future<void> settle() => Future<void>.delayed(Duration.zero);

    test('starts as guest once the initial session event lands', () async {
      repository = FakeAuthRepository();
      cubit = AuthCubit(repository);
      await settle();
      expect(cubit.state.status, AuthStatus.guest);
      expect(cubit.state.user, isNull);
    });

    test('unconfigured app is a guest immediately', () async {
      repository = FakeAuthRepository(configured: false);
      cubit = AuthCubit(repository);
      expect(cubit.state.status, AuthStatus.guest);

      await cubit.signIn(email: 'user@example.com', password: 'secret1');
      expect(cubit.state.failure, const ConfigurationFailure());
      expect(cubit.state.status, AuthStatus.guest);
    });

    test('restores a signed-in session and loads the profile', () async {
      repository = FakeAuthRepository(
        user: FakeAuthRepository.demoUser,
        profile: FakeAuthRepository.demoProfile,
      );
      cubit = AuthCubit(repository);
      await settle();
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.profile, FakeAuthRepository.demoProfile);
      expect(cubit.state.profileStatus, ProfileStatus.loaded);
    });

    test('sign-in success signs in and loads the profile', () async {
      repository = FakeAuthRepository(profile: FakeAuthRepository.demoProfile);
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signIn(email: 'user@example.com', password: 'secret1');
      await settle();
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.user, FakeAuthRepository.demoUser);
      expect(cubit.state.profile, FakeAuthRepository.demoProfile);
      expect(cubit.state.failure, isNull);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('demo sign-in uses the public demo account', () async {
      repository = FakeAuthRepository(profile: FakeAuthRepository.demoProfile);
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signInDemo();
      expect(repository.lastSignInEmail, DemoAccount.email);
      expect(cubit.state.status, AuthStatus.signedIn);
    });

    test('sign-in failure stays guest with the typed failure', () async {
      repository = FakeAuthRepository()
        ..failure = const InvalidCredentialsFailure();
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signIn(email: 'user@example.com', password: 'wrong');
      expect(cubit.state.status, AuthStatus.guest);
      expect(cubit.state.failure, const InvalidCredentialsFailure());
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('sign-up awaiting confirmation does not pretend signed in', () async {
      repository = FakeAuthRepository();
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signUp(
        fullName: 'Yousef',
        email: 'user@example.com',
        password: 'secret1',
      );
      expect(cubit.state.status, AuthStatus.guest);
      expect(cubit.state.notice, AuthNotice.confirmationRequired);
      expect(cubit.state.user, isNull);
    });

    test('sign-up with a session signs in', () async {
      repository = FakeAuthRepository()..signUpOutcome = SignUpOutcome.signedIn;
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signUp(
        fullName: 'Yousef',
        email: 'user@example.com',
        password: 'secret1',
      );
      await settle();
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.profile?.fullName, 'Yousef');
    });

    test('sign-out clears the user and profile', () async {
      repository = FakeAuthRepository(
        user: FakeAuthRepository.demoUser,
        profile: FakeAuthRepository.demoProfile,
      );
      cubit = AuthCubit(repository);
      await settle();

      await cubit.signOut();
      await settle();
      expect(cubit.state.status, AuthStatus.guest);
      expect(cubit.state.user, isNull);
      expect(cubit.state.profile, isNull);
    });

    test('password reset request announces the email', () async {
      repository = FakeAuthRepository();
      cubit = AuthCubit(repository);
      await settle();

      await cubit.requestPasswordReset('user@example.com');
      expect(repository.lastResetEmail, 'user@example.com');
      expect(cubit.state.notice, AuthNotice.passwordResetEmailSent);
    });

    test('recovery session sets a new password and signs in', () async {
      repository = FakeAuthRepository(profile: FakeAuthRepository.demoProfile);
      cubit = AuthCubit(repository);
      await settle();

      repository.emit(
        const AuthChange(
          AuthChangeKind.passwordRecovery,
          FakeAuthRepository.demoUser,
        ),
      );
      await settle();
      expect(cubit.state.status, AuthStatus.passwordRecovery);

      await cubit.updatePassword('new-secret1');
      await settle();
      expect(repository.lastUpdatedPassword, 'new-secret1');
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.notice, AuthNotice.passwordUpdated);
    });

    test('profile update saves and announces', () async {
      repository = FakeAuthRepository(
        user: FakeAuthRepository.demoUser,
        profile: FakeAuthRepository.demoProfile,
      );
      cubit = AuthCubit(repository);
      await settle();

      await cubit.updateProfile(fullName: 'New Name', phone: '01111111111');
      expect(cubit.state.profile?.fullName, 'New Name');
      expect(cubit.state.profile?.phone, '01111111111');
      expect(cubit.state.notice, AuthNotice.profileSaved);
      expect(cubit.state.isSavingProfile, isFalse);
    });

    test('a missing profile row surfaces the error status for retry', () async {
      repository = FakeAuthRepository(user: FakeAuthRepository.demoUser);
      cubit = AuthCubit(repository);
      await settle();
      expect(cubit.state.profileStatus, ProfileStatus.error);
      expect(cubit.state.profile, isNull);
      // The account itself is still signed in; only the row failed.
      expect(cubit.state.status, AuthStatus.signedIn);
    });
  });
}
