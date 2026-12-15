import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/l10n/gen/app_localizations_ar.dart';
import 'package:matjary/core/l10n/gen/app_localizations_en.dart';
import 'package:matjary/features/auth/presentation/auth_validators.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  group('name', () {
    test('requires a non-blank name', () {
      expect(AuthValidators.name(en, null), en.validationNameRequired);
      expect(AuthValidators.name(en, '   '), en.validationNameRequired);
      expect(AuthValidators.name(ar, ''), ar.validationNameRequired);
      expect(AuthValidators.name(en, 'Yousef'), isNull);
    });
  });

  group('email', () {
    test('accepts plain addresses and trims whitespace', () {
      for (final email in [
        'yousef@example.com',
        'first.last+tag@sub.domain.co',
        '  padded@example.com  ',
      ]) {
        expect(AuthValidators.email(en, email), isNull, reason: email);
      }
    });

    test('rejects missing and malformed addresses', () {
      expect(AuthValidators.email(en, null), en.validationEmailRequired);
      expect(AuthValidators.email(en, ' '), en.validationEmailRequired);
      for (final email in [
        'not-an-email',
        'missing@dot',
        '@example.com',
        'spaces in@example.com',
        'two@@example.com',
      ]) {
        expect(
          AuthValidators.email(en, email),
          en.validationEmailInvalid,
          reason: email,
        );
      }
      expect(AuthValidators.email(ar, 'nope'), ar.validationEmailInvalid);
    });
  });

  group('passwordPresent (sign-in)', () {
    test('only checks presence, never length', () {
      expect(
        AuthValidators.passwordPresent(en, null),
        en.validationPasswordRequired,
      );
      expect(
        AuthValidators.passwordPresent(en, ''),
        en.validationPasswordRequired,
      );
      // A short legacy password must not be rejected client-side.
      expect(AuthValidators.passwordPresent(en, 'abc'), isNull);
    });
  });

  group('newPassword (register/reset)', () {
    test('enforces the backend minimum length', () {
      expect(
        AuthValidators.newPassword(en, ''),
        en.validationPasswordRequired,
      );
      expect(
        AuthValidators.newPassword(en, '12345'),
        en.validationPasswordTooShort,
      );
      expect(AuthValidators.newPassword(en, '123456'), isNull);
      expect(
        AuthValidators.newPassword(ar, '12345'),
        ar.validationPasswordTooShort,
      );
    });
  });

  group('confirmPassword', () {
    test('must be present and match exactly', () {
      expect(
        AuthValidators.confirmPassword(en, '', 'secret1'),
        en.validationConfirmRequired,
      );
      expect(
        AuthValidators.confirmPassword(en, 'secret2', 'secret1'),
        en.validationPasswordsDoNotMatch,
      );
      expect(
        AuthValidators.confirmPassword(en, 'secret1 ', 'secret1'),
        en.validationPasswordsDoNotMatch,
      );
      expect(AuthValidators.confirmPassword(en, 'secret1', 'secret1'), isNull);
    });
  });
}
