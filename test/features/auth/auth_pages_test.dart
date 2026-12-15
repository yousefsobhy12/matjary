import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/app.dart';
import 'package:matjary/core/di/injection.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_preferences_repository.dart';

void main() {
  late FakeAuthRepository authRepository;

  Future<void> setUpApp(WidgetTester tester, {FakeAuthRepository? auth}) async {
    await getIt.reset();
    authRepository = auth ?? FakeAuthRepository();
    await configureDependencies(
      preferencesRepository: FakePreferencesRepository(
        const AppPreferences(
          language: AppLanguage.english,
          themeMode: AppThemeMode.light,
        ),
      ),
      authRepository: authRepository,
    );
    await getIt<PreferencesCubit>().load();
    await tester.pumpWidget(const MatjaryApp());
    await tester.pumpAndSettle();
  }

  tearDown(getIt.reset);

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> openLogin(WidgetTester tester) async {
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    // Indigo header identity and field icons.
    expect(find.text('Matjary'), findsOneWidget);
    expect(find.byIcon(Icons.mail_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  }

  testWidgets('login validates before calling the backend', (tester) async {
    await setUpApp(tester);
    await openLogin(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(authRepository.signInCalls, 0);

    await tester.enterText(field('Email'), 'not-an-email');
    await tester.enterText(field('Password'), 'secret1');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(authRepository.signInCalls, 0);
  });

  testWidgets('login failure shows the localized message', (tester) async {
    await setUpApp(
      tester,
      auth: FakeAuthRepository()..failure = const InvalidCredentialsFailure(),
    );
    await openLogin(tester);

    await tester.enterText(field('Email'), 'user@example.com');
    await tester.enterText(field('Password'), 'wrong-password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('register goes to OTP then sign-in, with no demo account', (
    tester,
  ) async {
    await setUpApp(tester);
    await openLogin(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsWidgets);
    expect(find.text('Matjary'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

    await tester.enterText(field('Full name'), 'Yousef');
    await tester.enterText(field('Email'), 'user@example.com');
    await tester.enterText(field('Password'), 'secret1');
    await tester.enterText(field('Confirm password'), 'secret2');
    await tester.scrollUntilVisible(
      find.text('Create account').last,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(field('Confirm password'), 'secret1');
    await tester.scrollUntilVisible(
      find.text('Create account').last,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('user@example.com'), findsOneWidget);
    expect(find.textContaining('Resend in'), findsOneWidget);

    await tester.enterText(field('Verification code'), '000000');
    await tester.tap(find.text('Verify email'));
    await tester.pumpAndSettle();
    expect(find.textContaining('incorrect or expired'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    await tester.scrollUntilVisible(
      find.text('Resend code'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(authRepository.resendOtpCalls, 1);
    expect(find.textContaining('new code is on its way'), findsOneWidget);

    await tester.enterText(field('Verification code'), '123456');
    await tester.tap(find.text('Verify email'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('Email verified'), findsOneWidget);
    expect(find.textContaining('demo account'), findsNothing);
  });

  testWidgets('forgot password resets with a code, not a link', (tester) async {
    await setUpApp(tester);
    await openLogin(tester);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password'), findsOneWidget);
    expect(find.textContaining('6-digit code'), findsOneWidget);

    await tester.enterText(field('Email'), 'user@example.com');
    await tester.tap(find.text('Send reset code'));
    await tester.pumpAndSettle();

    expect(authRepository.lastResetEmail, 'user@example.com');
    expect(find.text('Set a new password'), findsOneWidget);
    expect(find.textContaining('user@example.com'), findsWidgets);
    expect(find.textContaining('Resend in'), findsOneWidget);

    await tester.enterText(field('Verification code'), '000000');
    await tester.enterText(field('New password'), 'new-secret1');
    await tester.enterText(field('Confirm password'), 'new-secret1');
    await tester.scrollUntilVisible(
      find.text('Save new password'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save new password'));
    await tester.pumpAndSettle();
    expect(find.textContaining('incorrect or expired'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    await tester.scrollUntilVisible(
      find.text('Resend code'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(authRepository.resetCalls, 2);
    expect(find.textContaining('reset code is on its way'), findsOneWidget);

    await tester.enterText(field('Verification code'), '123456');
    await tester.scrollUntilVisible(
      find.text('Save new password'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save new password'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.textContaining('Password updated'), findsOneWidget);
  });

  testWidgets('signed-in profile edits, saves and signs out', (tester) async {
    await setUpApp(
      tester,
      auth: FakeAuthRepository(
        user: FakeAuthRepository.testUser,
        profile: FakeAuthRepository.testProfile,
      ),
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Test Customer'), findsWidgets);
    expect(find.text('customer@example.com'), findsWidgets);

    await tester.enterText(field('Full name'), 'Renamed Customer');
    await tester.scrollUntilVisible(
      find.text('Save changes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    // The snackbar counts down and leaves on its own, so pump
    // a bounded span instead of settling past its lifetime.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(find.text('Renamed Customer'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);

    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(authRepository.signOutCalls, 1);
    // The guest section sits at the top of the list the test
    // scrolled down; scroll back to it.
    await tester.scrollUntilVisible(
      find.text('You are browsing as a guest'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('You are browsing as a guest'), findsOneWidget);
  });
}
