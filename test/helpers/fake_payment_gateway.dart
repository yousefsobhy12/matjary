import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';

/// In-memory Paymob screen: reports [outcome] without native
/// code, and records the sessions it was asked to open.
class FakePaymentGateway implements PaymentGateway {
  new({this.outcome = PaymentGatewayOutcome.success, this.gate});

  PaymentGatewayOutcome outcome;

  /// When set, the screen stays open until it completes.
  Future<void>? gate;

  int payCalls = 0;
  PaymentSession? lastSession;

  @override
  Future<PaymentGatewayOutcome> pay(PaymentSession session) async {
    payCalls++;
    lastSession = session;
    final gate = this.gate;
    if (gate != null) await gate;
    return outcome;
  }
}
