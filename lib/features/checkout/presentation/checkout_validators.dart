import 'package:matjary/core/l10n/l10n.dart';

/// Form validation for the checkout address, localized at the
/// call site. The backend stays the final authority (the
/// address columns are `not null` and the governorate must
/// reference a shipping rate); these rules exist so the
/// customer hears about a missing field before the order is
/// attempted, not after.
abstract final class CheckoutValidators {
  /// Egyptian mobile: `01` plus a carrier digit (0/1/2/5) and
  /// eight more digits, with an optional `+20` country code
  /// instead of the leading zero. Spaces are ignored.
  static final RegExp _phonePattern = RegExp(r'^(\+20|0)1[0125]\d{8}$');

  static String? recipientName(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) {
      return l10n.validationNameRequired;
    }
    return null;
  }

  static String? phone(AppLocalizations l10n, String? value) {
    final phone = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (phone.isEmpty) return l10n.validationPhoneRequired;
    if (!_phonePattern.hasMatch(phone)) {
      return l10n.validationPhoneInvalid;
    }
    return null;
  }

  /// For the profile phone, which may stay empty: an entered
  /// number must still be a valid Egyptian mobile.
  static String? phoneOptional(AppLocalizations l10n, String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    return phone(l10n, value);
  }

  static String? governorate(AppLocalizations l10n, String? value) {
    if (value == null || value.isEmpty) {
      return l10n.validationGovernorateRequired;
    }
    return null;
  }

  static String? city(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) {
      return l10n.validationCityRequired;
    }
    return null;
  }

  static String? street(AppLocalizations l10n, String? value) {
    if (value == null || value.trim().isEmpty) {
      return l10n.validationStreetRequired;
    }
    return null;
  }
}
