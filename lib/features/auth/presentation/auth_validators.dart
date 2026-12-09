import 'package:matjary/core/l10n/l10n.dart';

/// Form validation for the auth screens, localized at the call site.
///
/// The password minimum matches the Supabase Auth configuration
/// (6 characters); the backend remains the final authority and its
/// rejection is mapped to a localized failure.
abstract final class AuthValidators {
  static const int minPasswordLength = 6;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) {
      return l10n.validationNameRequired;
    }
    return null;
  }

  static String? email(AppLocalizations l10n, String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n.validationEmailRequired;
    if (!_emailPattern.hasMatch(email)) return l10n.validationEmailInvalid;
    return null;
  }

  /// For sign-in: only presence, so an existing password is never
  /// rejected by a client-side rule it predates.
  static String? passwordPresent(AppLocalizations l10n, String? value) {
    if (value == null || value.isEmpty) {
      return l10n.validationPasswordRequired;
    }
    return null;
  }

  /// For register/reset: presence plus the backend minimum length.
  static String? newPassword(AppLocalizations l10n, String? value) {
    if (value == null || value.isEmpty) {
      return l10n.validationPasswordRequired;
    }
    if (value.length < minPasswordLength) {
      return l10n.validationPasswordTooShort;
    }
    return null;
  }

  static String? confirmPassword(
    AppLocalizations l10n,
    String? value,
    String password,
  ) {
    if (value == null || value.isEmpty) {
      return l10n.validationConfirmRequired;
    }
    if (value != password) return l10n.validationPasswordsDoNotMatch;
    return null;
  }
}
