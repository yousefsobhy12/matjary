import 'package:equatable/equatable.dart';

/// Base type for every expected failure in the app.
///
/// Repositories return `Either<Failure, T>` instead of throwing, and the
/// UI maps each failure to a localized message. Raw backend errors
/// never reach the UI.
sealed class Failure extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Something went wrong that has no more specific failure type yet.
final class UnexpectedFailure extends Failure {
  const new();
}

/// The backend rejected the request (server or database error).
final class ServerFailure extends Failure {
  const new();
}

/// The device could not reach the backend.
final class NetworkFailure extends Failure {
  const new();
}

/// The app was built/run without its Supabase `--dart-define` values,
/// so account features cannot work. Guest browsing still does.
final class ConfigurationFailure extends Failure {
  const new();
}

/// Wrong email or password. Deliberately does not say which one.
final class InvalidCredentialsFailure extends Failure {
  const new();
}

/// The account exists but its email address is not confirmed yet.
final class EmailNotConfirmedFailure extends Failure {
  const new();
}

/// The email verification code is wrong or expired.
final class InvalidOtpFailure extends Failure {
  const new();
}

/// Sign-up with an email that already has an account.
final class EmailAlreadyRegisteredFailure extends Failure {
  const new();
}

/// The password does not meet the backend password policy.
final class WeakPasswordFailure extends Failure {
  const new();
}

/// Too many attempts; the backend asks the user to wait.
final class RateLimitFailure extends Failure {
  const new();
}

/// The thing asked for does not exist, or is no longer active
/// (a product removed from the store, for example).
final class NotFoundFailure extends Failure {
  const new();
}

/// The session is missing or expired; signing in again is required.
final class SessionExpiredFailure extends Failure {
  const new();
}

/// The cart already holds every unit in stock, so no more can be
/// added. The backend re-checks stock at order time.
final class StockLimitFailure extends Failure {
  const new();
}

/// Checkout was confirmed with an empty cart — the lines were
/// removed (or ordered) somewhere else first. The `place_order`
/// RPC reports this as `matjary:cart_empty`.
final class EmptyCartFailure extends Failure {
  const new();
}

/// A cart line no longer fits the stock left when the order was
/// placed. Someone bought the last units first; the cart needs
/// adjusting before ordering again.
final class InsufficientStockFailure extends Failure {
  const new();
}

/// A cart line's product (or its variant) is no longer sold, so
/// the order cannot include it.
final class ProductUnavailableFailure extends Failure {
  const new();
}

/// The promo code stopped being valid between the cart check and
/// placing the order (expired, exhausted, or the subtotal fell
/// below its minimum). The order can go through without it.
final class InvalidPromoFailure extends Failure {
  const new();
}

/// Delivery to the address's governorate is not available right
/// now (its shipping rate is inactive).
final class ShippingUnavailableFailure extends Failure {
  const new();
}

/// The saved delivery address the order pointed at no longer
/// exists, so the address needs entering again.
final class AddressNotFoundFailure extends Failure {
  const new();
}

/// Online payment could not be started or confirmed: the
/// payment backend is not configured yet, or the provider
/// rejected the attempt. The order itself is safe; paying can
/// be retried from the result screen.
final class PaymentUnavailableFailure extends Failure {
  const new();
}

/// The order was already paid (the webhook settled it while
/// the result screen showed a failure), so it cannot be
/// abandoned or have its cart restored. The app re-reads the
/// payment and shows success instead.
final class PaymentAlreadyPaidFailure extends Failure {
  const new();
}

/// The payment is still being confirmed, so leaving must not
/// cancel the order or restore the cart yet — the webhook may
/// still settle it.
final class PaymentStillConfirmingFailure extends Failure {
  const new();
}

/// The order can no longer be cancelled from the app: only a
/// still-pending order can (a paid one is already confirmed
/// by the webhook). The `cancel_order` RPC reports this as
/// `matjary:order_not_cancellable`.
final class OrderNotCancellableFailure extends Failure {
  const new();
}

/// The demo courier simulation cannot advance this order: it
/// is delivered or cancelled already, or it is an unpaid
/// online order the Paymob webhook has not confirmed yet.
/// The `simulate_courier_step` RPC reports this as
/// `matjary:simulation_not_available`.
final class SimulationUnavailableFailure extends Failure {
  const new();
}
