import 'package:flutter_paymob_sdk/flutter_paymob_sdk.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';

/// [PaymentGateway] on the official Paymob Flutter SDK. The
/// session's public key and client secret come from the
/// `paymob-create-intention` Edge Function; the secret key
/// never reaches the app.
///
/// The SDK result is only how the payment screen closed. The
/// order is settled by the webhook writing the `payments`
/// row, which the checkout cubit polls after this returns —
/// a "successful" screen with no webhook confirmation stays
/// honestly pending instead of pretending to be paid.
class PaymobPaymentGateway implements PaymentGateway {
  new({PaymobService? service}) : _service = service ?? PaymobService();

  final PaymobService _service;

  @override
  Future<PaymentGatewayOutcome> pay(PaymentSession session) async {
    final result = await _service.payWithPaymob(
      publicKey: session.publicKey,
      clientSecret: session.clientSecret,
      customization: const PaymobCustomization(
        appName: 'Matjary',
        androidAppLogo: 'ic_launcher',
        // No saved cards in the MVP: the card-token callback
        // is out of scope, so the option stays hidden.
        showSaveCard: false,
        saveCardDefault: false,
        // Matjary shows its own result screen (settled by the
        // webhook), not the SDK's claim.
        showTransactionResult: false,
      ),
    );
    return switch (result.status) {
      PaymentStatus.successful => PaymentGatewayOutcome.success,
      PaymentStatus.failure => PaymentGatewayOutcome.failure,
      PaymentStatus.cancelled => PaymentGatewayOutcome.cancelled,
      PaymentStatus.pending => PaymentGatewayOutcome.pending,
    };
  }
}
