import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';

/// Where the session stands. [unknown] only lasts until the persisted
/// session is restored at app start, so guards do not bounce a
/// signed-in user to login on the first frame.
enum AuthStatus { unknown, guest, signedIn, passwordRecovery }

enum ProfileStatus { idle, loading, loaded, error }

/// One-off successes the UI announces once (banner or snackbar).
enum AuthNotice {
  confirmationRequired,
  emailVerified,
  accountReady,
  otpResent,
  passwordResetEmailSent,
  passwordUpdated,
  profileSaved,
}

class AuthState extends Equatable {
  const new({
    this.status = AuthStatus.unknown,
    this.user,
    this.profile,
    this.profileStatus = ProfileStatus.idle,
    this.isSubmitting = false,
    this.isSavingProfile = false,
    this.failure,
    this.notice,
    this.pendingConfirmationEmail,
  });

  final AuthStatus status;
  final AppUser? user;
  final UserProfile? profile;
  final ProfileStatus profileStatus;

  /// An auth action (sign in/up/out, reset) is in flight.
  final bool isSubmitting;

  /// A profile save is in flight.
  final bool isSavingProfile;

  /// The last action's failure, shown as a localized banner.
  final Failure? failure;

  final AuthNotice? notice;

  /// Email awaiting OTP confirmation after sign-up.
  final String? pendingConfirmationEmail;

  bool get isSignedIn =>
      status == AuthStatus.signedIn || status == AuthStatus.passwordRecovery;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    UserProfile? profile,
    ProfileStatus? profileStatus,
    bool? isSubmitting,
    bool? isSavingProfile,
    Failure? failure,
    AuthNotice? notice,
    String? pendingConfirmationEmail,
    bool clearPendingConfirmationEmail = false,
    bool clearUser = false,
    bool clearProfile = false,
    bool clearFailure = false,
    bool clearNotice = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : user ?? this.user,
      profile: clearProfile ? null : profile ?? this.profile,
      profileStatus: profileStatus ?? this.profileStatus,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSavingProfile: isSavingProfile ?? this.isSavingProfile,
      failure: clearFailure ? null : failure ?? this.failure,
      notice: clearNotice ? null : notice ?? this.notice,
      pendingConfirmationEmail: clearPendingConfirmationEmail
          ? null
          : pendingConfirmationEmail ?? this.pendingConfirmationEmail,
    );
  }

  @override
  List<Object?> get props => [
    status,
    user,
    profile,
    profileStatus,
    isSubmitting,
    isSavingProfile,
    failure,
    notice,
    pendingConfirmationEmail,
  ];
}
