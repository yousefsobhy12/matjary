import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/l10n/l10n.dart';

/// The localized, user-facing explanation of a [Failure]. This is
/// the only place failures become words, so raw backend messages
/// can never leak into the UI.
extension FailureMessage on Failure {
  String localized(AppLocalizations l10n) {
    return switch (this) {
      InvalidCredentialsFailure() => l10n.failureInvalidCredentials,
      EmailNotConfirmedFailure() => l10n.failureEmailNotConfirmed,
      InvalidOtpFailure() => l10n.failureInvalidOtp,
      EmailAlreadyRegisteredFailure() => l10n.failureEmailAlreadyRegistered,
      WeakPasswordFailure() => l10n.failureWeakPassword,
      RateLimitFailure() => l10n.failureRateLimit,
      NetworkFailure() => l10n.failureNetwork,
      ServerFailure() => l10n.failureServer,
      ConfigurationFailure() => l10n.failureConfiguration,
      NotFoundFailure() => l10n.failureNotFound,
      SessionExpiredFailure() => l10n.failureSessionExpired,
      StockLimitFailure() => l10n.failureStockLimit,
      EmptyCartFailure() => l10n.failureEmptyCart,
      InsufficientStockFailure() => l10n.failureInsufficientStock,
      ProductUnavailableFailure() => l10n.failureProductUnavailable,
      InvalidPromoFailure() => l10n.failureInvalidPromo,
      ShippingUnavailableFailure() => l10n.failureShippingUnavailable,
      AddressNotFoundFailure() => l10n.failureAddressNotFound,
      PaymentUnavailableFailure() => l10n.failurePaymentUnavailable,
      PaymentAlreadyPaidFailure() => l10n.failurePaymentAlreadyPaid,
      PaymentStillConfirmingFailure() => l10n.failurePaymentStillConfirming,
      OrderNotCancellableFailure() => l10n.failureOrderNotCancellable,
      SimulationUnavailableFailure() => l10n.failureSimulationUnavailable,
      UnexpectedFailure() => l10n.failureUnexpected,
    };
  }
}
