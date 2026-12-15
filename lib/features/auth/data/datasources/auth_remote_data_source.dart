import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';

/// The backend calls behind [AuthRepository].
///
/// Implementations throw the backend's own exceptions; the repository
/// maps them to typed failures. Splitting this out keeps the mapping
/// testable with a fake instead of a live backend.
abstract interface class AuthRemoteDataSource {
  AppUser? get currentUser;

  Stream<AuthChange> authStateChanges();

  Future<SignUpOutcome> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> verifyEmailOtp({required String email, required String token});

  Future<void> resendEmailOtp(String email);

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> requestPasswordReset(String email);

  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  });

  Future<void> updatePassword(String newPassword);

  Future<UserProfile> fetchProfile(AppUser user);

  Future<UserProfile> updateProfile({
    required AppUser user,
    required String fullName,
    String? phone,
  });
}
