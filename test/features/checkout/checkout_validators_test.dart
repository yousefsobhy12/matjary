import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/l10n/gen/app_localizations_en.dart';
import 'package:matjary/features/checkout/presentation/checkout_validators.dart';

void main() {
  final l10n = AppLocalizationsEn();

  group('phone', () {
    test('accepts Egyptian mobiles, with or without +20', () {
      for (final phone in [
        '01012345678',
        '01112345678',
        '01212345678',
        '01512345678',
        '+201012345678',
        '0101 234 5678',
      ]) {
        expect(CheckoutValidators.phone(l10n, phone), isNull, reason: phone);
      }
    });

    test('rejects landlines, short numbers and junk', () {
      for (final phone in ['0223456789', '0101234567', '01312345678', 'abc']) {
        expect(
          CheckoutValidators.phone(l10n, phone),
          l10n.validationPhoneInvalid,
          reason: phone,
        );
      }
      expect(
        CheckoutValidators.phone(l10n, '  '),
        l10n.validationPhoneRequired,
      );
    });
  });

  test('required fields reject blanks', () {
    expect(
      CheckoutValidators.recipientName(l10n, ''),
      l10n.validationNameRequired,
    );
    expect(CheckoutValidators.city(l10n, null), l10n.validationCityRequired);
    expect(CheckoutValidators.street(l10n, ' '), l10n.validationStreetRequired);
    expect(
      CheckoutValidators.governorate(l10n, null),
      l10n.validationGovernorateRequired,
    );
    expect(CheckoutValidators.city(l10n, 'Nasr City'), isNull);
  });
}
