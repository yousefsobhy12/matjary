import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/gen/app_localizations_ar.dart';
import 'package:matjary/core/l10n/gen/app_localizations_en.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  // Every failure the app can surface. The sealed switch in
  // FailureMessage already forces a mapping per type; this
  // list pins that each mapping is a real localized sentence
  // in both languages and never a raw backend code.
  const failures = <Failure>[
    UnexpectedFailure(),
    ServerFailure(),
    NetworkFailure(),
    ConfigurationFailure(),
    InvalidCredentialsFailure(),
    InvalidOtpFailure(),
    EmailNotConfirmedFailure(),
    EmailAlreadyRegisteredFailure(),
    WeakPasswordFailure(),
    RateLimitFailure(),
    NotFoundFailure(),
    SessionExpiredFailure(),
    StockLimitFailure(),
    EmptyCartFailure(),
    InsufficientStockFailure(),
    ProductUnavailableFailure(),
    InvalidPromoFailure(),
    ShippingUnavailableFailure(),
    AddressNotFoundFailure(),
    PaymentUnavailableFailure(),
    PaymentAlreadyPaidFailure(),
    PaymentStillConfirmingFailure(),
    OrderNotCancellableFailure(),
    SimulationUnavailableFailure(),
  ];

  test('every failure has a non-empty message in both languages', () {
    for (final failure in failures) {
      expect(failure.localized(en).trim(), isNotEmpty, reason: '$failure en');
      expect(failure.localized(ar).trim(), isNotEmpty, reason: '$failure ar');
    }
  });

  test('messages never leak raw backend codes or SQL', () {
    for (final failure in failures) {
      for (final message in [failure.localized(en), failure.localized(ar)]) {
        expect(message, isNot(contains('matjary:')), reason: message);
        expect(message.toLowerCase(), isNot(contains('sqlstate')));
        expect(message.toLowerCase(), isNot(contains('postgrest')));
        expect(message.toLowerCase(), isNot(contains('permission denied')));
      }
    }
  });

  test('distinct failures do not collapse into one message', () {
    final messages = failures.map((f) => f.localized(en)).toSet();
    expect(messages, hasLength(failures.length));
  });
}
