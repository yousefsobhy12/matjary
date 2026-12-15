import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';

/// What a sign-up produced. Email confirmation is on, so a new account
/// usually has no session until the emailed OTP is verified; the UI
/// must say so instead of pretending the user is signed in.
enum SignUpOutcome { signedIn, confirmationRequired }

/// Session changes the app reacts to, translated from the backend's
/// auth events so the domain stays free of backend types.
enum AuthChangeKind {
  /// The persisted session (or its absence) at app start.
  initial,

  signedIn,
  signedOut,

  /// A password-recovery session exists (the emailed code was
  /// verified) and a new password may now be set.
  passwordRecovery,

  userUpdated,
}

/// One session change: its kind, and the account it belongs to
/// (`null` when signed out).
class AuthChange {
  const new(this.kind, this.user);

  final AuthChangeKind kind;
  final AppUser? user;
}

/// Accounts and the basic profile. Every operation returns
/// `Either<Failure, T>`; backend errors are mapped to typed failures
/// in the data layer and never shown raw.
abstract interface class AuthRepository {
  /// False when the app was run without its Supabase defines: guest
  /// browsing works, account actions report [ConfigurationFailure].
  bool get isConfigured;

  /// The restored session's user, if any, before the first
  /// [authStateChanges] event arrives.
  AppUser? get currentUser;

  Stream<AuthChange> authStateChanges();

  Future<Either<Failure, SignUpOutcome>> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Verifies the sign-up email OTP. Verification may create a
  /// session; callers that want the sign-in screen next sign out.
  Future<Either<Failure, Unit>> verifyEmailOtp({
    required String email,
    required String token,
  });

  /// Sends a fresh sign-up confirmation OTP to [email].
  Future<Either<Failure, Unit>> resendEmailOtp(String email);

  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, Unit>> signOut();

  /// Sends the password-recovery email with a 6-digit code. Like
  /// sign-up confirmation, this is a code entered in the app, not a
  /// link.
  Future<Either<Failure, Unit>> requestPasswordReset(String email);

  /// Verifies the password-recovery OTP. Verification creates a
  /// recovery session so [updatePassword] can run; callers sign out
  /// afterwards so the user signs in with the new password.
  Future<Either<Failure, Unit>> verifyRecoveryOtp({
    required String email,
    required String token,
  });

  /// Sets a new password for the current (recovery) session.
  Future<Either<Failure, Unit>> updatePassword(String newPassword);

  /// The signed-in user's profile row, created by the sign-up trigger.
  Future<Either<Failure, UserProfile>> fetchProfile();

  Future<Either<Failure, UserProfile>> updateProfile({
    required String fullName,
    String? phone,
  });
}
