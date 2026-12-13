import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// What the Paymob payment screen reported when it closed.
/// This is a UI hint only: the order is paid when the webhook
/// says so in the `payments` table, never because the screen
/// claimed success.
enum PaymentGatewayOutcome { success, failure, pending, cancelled }

/// Opens the provider's payment screen for a [PaymentSession]
/// and reports how it closed. Behind an interface so tests
/// fake the native SDK, the same way the map pin picker fakes
/// its tiles and GPS.
abstract class PaymentGateway {
  /// Shows the payment screen once for [session]. The caller
  /// keeps its pay button inert until this completes, so the
  /// screen cannot open twice for one attempt.
  Future<PaymentGatewayOutcome> pay(PaymentSession session);
}
