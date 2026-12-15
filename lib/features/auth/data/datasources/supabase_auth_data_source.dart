import 'package:matjary/core/config/supabase_config.dart';
import 'package:matjary/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:matjary/features/auth/domain/entities/app_user.dart';
import 'package:matjary/features/auth/domain/entities/user_profile.dart';
import 'package:matjary/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [AuthRemoteDataSource] on Supabase Auth + the `profiles` table.
///
/// Only the publishable key ever reaches this client (see
/// [SupabaseConfig]); row level security limits every query to the
/// signed-in user's own row.
class SupabaseAuthDataSource implements AuthRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _profileColumns = 'id, full_name, phone, avatar_url';

  @override
  AppUser? get currentUser => _toAppUser(_client.auth.currentUser);

  @override
  Stream<AuthChange> authStateChanges() {
    return _client.auth.onAuthStateChange.map(
      (state) => AuthChange(switch (state.event) {
        supabase.AuthChangeEvent.initialSession => AuthChangeKind.initial,
        supabase.AuthChangeEvent.signedIn => AuthChangeKind.signedIn,
        supabase.AuthChangeEvent.signedOut => AuthChangeKind.signedOut,
        supabase.AuthChangeEvent.passwordRecovery =>
          AuthChangeKind.passwordRecovery,
        supabase.AuthChangeEvent.userUpdated => AuthChangeKind.userUpdated,
        supabase.AuthChangeEvent.tokenRefreshed => AuthChangeKind.signedIn,
        // Deprecated / MFA events carry no session change we act on;
        // reporting the current user keeps the state truthful.
        _ => AuthChangeKind.userUpdated,
      }, _toAppUser(state.session?.user)),
    );
  }

  @override
  Future<SignUpOutcome> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      // The sign-up trigger copies this into profiles.full_name.
      data: {'full_name': fullName},
    );
    // Email confirmation is on: no session until the OTP is verified.
    return response.session == null
        ? SignUpOutcome.confirmationRequired
        : SignUpOutcome.signedIn;
  }

  @override
  Future<void> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: supabase.OtpType.signup,
    );
  }

  @override
  Future<void> resendEmailOtp(String email) async {
    await _client.auth.resend(type: supabase.OtpType.signup, email: email);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = _toAppUser(response.user);
    if (user == null) {
      throw const supabase.AuthException(
        'Sign-in returned no user.',
        code: 'invalid_credentials',
      );
    }
    return user;
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> requestPasswordReset(String email) {
    // No redirect: the recovery email carries a 6-digit code that is
    // entered in the app, exactly like sign-up confirmation.
    return _client.auth.resetPasswordForEmail(email);
  }

  @override
  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: supabase.OtpType.recovery,
    );
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(
      supabase.UserAttributes(password: newPassword),
    );
  }

  @override
  Future<UserProfile> fetchProfile(AppUser user) async {
    final row = await _client
        .from('profiles')
        .select(_profileColumns)
        .eq('id', user.id)
        .maybeSingle();
    if (row != null) return _toProfile(user, row);

    // The sign-up trigger normally creates the row. If it is missing
    // (an account from before the trigger), create it from what the
    // auth user carries instead of failing the profile screen.
    final created = await _client
        .from('profiles')
        .upsert({'id': user.id, 'full_name': user.fullName})
        .select(_profileColumns)
        .single();
    return _toProfile(user, created);
  }

  @override
  Future<UserProfile> updateProfile({
    required AppUser user,
    required String fullName,
    String? phone,
  }) async {
    // Upsert, so saving also repairs a missing row. RLS allows
    // insert/update of the own row only.
    final row = await _client
        .from('profiles')
        .upsert({'id': user.id, 'full_name': fullName, 'phone': phone})
        .select(_profileColumns)
        .single();
    return _toProfile(user, row);
  }

  AppUser? _toAppUser(supabase.User? user) {
    if (user == null) return null;
    final fullName = user.userMetadata?['full_name'];
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      fullName: fullName is String ? fullName : null,
    );
  }

  UserProfile _toProfile(AppUser user, Map<String, dynamic> row) {
    return UserProfile(
      id: user.id,
      email: user.email,
      fullName: row['full_name'] as String?,
      phone: row['phone'] as String?,
      avatarUrl: row['avatar_url'] as String?,
    );
  }
}
