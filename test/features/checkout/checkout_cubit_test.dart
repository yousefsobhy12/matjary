import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_state.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';
import '../../helpers/fake_checkout_repository.dart';
import '../../helpers/fake_payment_gateway.dart';

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeCartRepository cartRepository;
  late CartCubit cartCubit;
  late FakeCheckoutRepository checkoutRepository;
  late CheckoutCubit cubit;
  late FakePaymentGateway paymentGateway;

  const draft = DeliveryAddress(
    recipientName: 'Test Customer',
    phone: '01012345678',
    governorateCode: 'cairo',
    city: 'Nasr City',
    street: 'Abbas El Akkad',
    latitude: 30.0511,
    longitude: 31.3656,
  );

  Future<void> setUpSignedIn({
    List<dynamic>? lines,
    DeliveryAddress? savedAddress,
    Failure? checkoutFailure,
    Failure? placeFailure,
    Failure? paymentFailure,
    Failure? abandonFailure,
    List<OrderPayment?>? paymentStates,
    PaymentGatewayOutcome gatewayOutcome = PaymentGatewayOutcome.success,
  }) async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.testUser.email,
      password: 'demo-password',
    );
    cartRepository = FakeCartRepository(
      lines: lines == null ? [FakeCartRepository.sampleLine] : lines.cast(),
    );
    cartCubit = CartCubit(cartRepository, authCubit);
    checkoutRepository = FakeCheckoutRepository(
      savedAddress: savedAddress,
      failure: checkoutFailure,
      placeFailure: placeFailure,
      paymentFailure: paymentFailure,
      abandonFailure: abandonFailure,
      paymentStates: paymentStates,
    );
    paymentGateway = FakePaymentGateway(outcome: gatewayOutcome);
    cubit = CheckoutCubit(
      checkoutRepository,
      cartCubit,
      paymentGateway: paymentGateway,
      pollInterval: Duration.zero,
      pollAttempts: 3,
    );
  }

  group('load', () {
    blocTest<CheckoutCubit, CheckoutState>(
      'ready with the cheapest governorate picked by default',
      setUp: setUpSignedIn,
      build: () => cubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const CheckoutState(),
        isA<CheckoutState>()
            .having((s) => s.status, 'status', CheckoutStatus.ready)
            .having((s) => s.rates.length, 'rates', 3)
            .having((s) => s.governorateCode, 'governorate', 'cairo')
            .having((s) => s.pinDropped, 'pinDropped', isFalse),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'saved address pre-selects its governorate and pin',
      setUp: () =>
          setUpSignedIn(savedAddress: FakeCheckoutRepository.sampleAddress),
      build: () => cubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const CheckoutState(),
        isA<CheckoutState>()
            .having((s) => s.status, 'status', CheckoutStatus.ready)
            .having((s) => s.governorateCode, 'governorate', 'alexandria')
            .having((s) => s.pinDropped, 'pinDropped', isTrue)
            .having((s) => s.latitude, 'latitude', 31.2156),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'empty cart is its own state, rates are not fetched',
      setUp: () => setUpSignedIn(lines: const []),
      build: () => cubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const CheckoutState(),
        isA<CheckoutState>().having(
          (s) => s.status,
          'status',
          CheckoutStatus.empty,
        ),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'a load failure is the error state with the failure kept',
      setUp: () => setUpSignedIn(checkoutFailure: const NetworkFailure()),
      build: () => cubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const CheckoutState(),
        isA<CheckoutState>()
            .having((s) => s.status, 'status', CheckoutStatus.error)
            .having((s) => s.failure, 'failure', const NetworkFailure()),
      ],
    );
  });

  group('placeOrder', () {
    test('saves the address, places with the promo, succeeds', () async {
      await setUpSignedIn();
      await cubit.load();
      await cartCubit.applyPromo('WELCOME10');
      expect(cartCubit.state.promo?.code, 'WELCOME10');

      // The RPC empties the server cart; mirror that in the
      // fake so the cubit's refresh reads an empty cart.
      cartRepository.lines = const [];
      final failure = await cubit.placeOrder(draft);

      expect(failure, isNull);
      expect(checkoutRepository.saveCalls, 1);
      expect(checkoutRepository.lastPlacedAddressId, startsWith('addr-new'));
      expect(checkoutRepository.lastPlacedPromoCode, 'WELCOME10');
      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.order?.shortId, '9F2C1A4B');
      // 55,000 subtotal - 200 capped discount + 50 Cairo shipping.
      expect(cubit.state.paidTotal, 54850);
      // The app-wide cart mirrors the emptied server cart.
      await Future<void>.delayed(Duration.zero);
      expect(cartCubit.state.lines, isEmpty);
      expect(cartCubit.state.promo, isNull);
    });

    test('a double tap places only one order', () async {
      await setUpSignedIn();
      await cubit.load();
      final gate = Completer<void>();
      checkoutRepository.gate = gate.future;

      final first = cubit.placeOrder(draft);
      final second = cubit.placeOrder(draft);
      gate.complete();
      await Future.wait([first, second]);

      expect(checkoutRepository.placeCalls, 1);
      expect(cubit.state.status, CheckoutStatus.success);
    });

    test('insufficient stock keeps the form and the saved address', () async {
      await setUpSignedIn(placeFailure: const InsufficientStockFailure());
      await cubit.load();

      final failure = await cubit.placeOrder(draft);

      expect(failure, const InsufficientStockFailure());
      expect(cubit.state.status, CheckoutStatus.ready);
      expect(cubit.state.placing, isFalse);
      expect(cubit.state.selectedAddress?.id, startsWith('addr-new'));
    });

    test('a dead promo is dropped so the retry can succeed', () async {
      await setUpSignedIn(placeFailure: const InvalidPromoFailure());
      await cubit.load();
      await cartCubit.applyPromo('WELCOME10');
      expect(cartCubit.state.promo, isNotNull);

      final failure = await cubit.placeOrder(draft);

      expect(failure, const InvalidPromoFailure());
      expect(cartCubit.state.promo, isNull);
      expect(cubit.state.status, CheckoutStatus.ready);
    });

    test('an empty-cart rejection swaps to the empty state', () async {
      await setUpSignedIn(placeFailure: const EmptyCartFailure());
      await cubit.load();

      final failure = await cubit.placeOrder(draft);

      expect(failure, const EmptyCartFailure());
      expect(cubit.state.status, CheckoutStatus.empty);
    });
  });

  group('governorate and pin', () {
    test('picking a governorate moves the shipping fee', () async {
      await setUpSignedIn();
      await cubit.load();

      cubit.selectGovernorate('alexandria');

      expect(cubit.state.selectedRate?.fee, 65);
      final totals = cubit.state.totalsFor(cartCubit.state.totals);
      expect(totals.shippingFee, 65);
      expect(totals.total, 55065);
    });

    test('moving the pin drops it', () async {
      await setUpSignedIn();
      await cubit.load();
      expect(cubit.state.pinDropped, isFalse);

      cubit.pinMoved(30.0511, 31.3656);

      expect(cubit.state.pinDropped, isTrue);
      expect(cubit.state.latitude, 30.0511);
    });
  });

  group('online payment', () {
    const paidCard = OrderPayment(
      status: OrderPaymentStatus.paid,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );
    const pendingCard = OrderPayment(
      status: OrderPaymentStatus.pending,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );
    const failedCard = OrderPayment(
      status: OrderPaymentStatus.failed,
      method: CheckoutPaymentMethod.card,
      amount: 55050,
    );

    Future<void> placeCardOrder() async {
      await cubit.load();
      cubit.selectPaymentMethod(CheckoutPaymentMethod.card);
      cartRepository.lines = const [];
      final failure = await cubit.placeOrder(draft);
      expect(failure, isNull);
      // The payment attempt runs unawaited behind the result
      // screen; let it settle.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    test('card order pays through Paymob and the webhook row '
        'settles it', () async {
      await setUpSignedIn(paymentStates: [pendingCard, paidCard]);
      await placeCardOrder();

      expect(checkoutRepository.lastPlacedMethod, CheckoutPaymentMethod.card);
      expect(checkoutRepository.createSessionCalls, 1);
      expect(paymentGateway.payCalls, 1);
      expect(paymentGateway.lastSession?.publicKey, 'pk_test_fake');
      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.paidOnline, isTrue);
    });

    test('screen success alone never settles: still pending '
        'stays pending', () async {
      await setUpSignedIn(paymentStates: [pendingCard]);
      await placeCardOrder();

      expect(cubit.state.status, CheckoutStatus.payment);
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.pending);
      expect(cubit.state.paidOnline, isFalse);
    });

    test('check again settles once the webhook lands', () async {
      await setUpSignedIn(
        paymentStates: [pendingCard, pendingCard, pendingCard, paidCard],
      );
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.pending);

      await cubit.checkPaymentAgain();

      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.paidOnline, isTrue);
      // Checking again never opens a second payment screen.
      expect(paymentGateway.payCalls, 1);
      expect(checkoutRepository.createSessionCalls, 1);
    });

    test('a failed attempt retries payment for the same order', () async {
      await setUpSignedIn(
        paymentStates: [failedCard, paidCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      await placeCardOrder();
      expect(cubit.state.status, CheckoutStatus.payment);
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.failed);
      expect(checkoutRepository.placeCalls, 1);

      paymentGateway.outcome = PaymentGatewayOutcome.success;
      await cubit.retryPayment();

      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.paidOnline, isTrue);
      // Same order, new attempt: no second place_order.
      expect(checkoutRepository.placeCalls, 1);
      expect(checkoutRepository.createSessionCalls, 2);
      expect(paymentGateway.payCalls, 2);
    });

    test('cancelling the screen is its own phase', () async {
      await setUpSignedIn(
        paymentStates: [pendingCard],
        gatewayOutcome: PaymentGatewayOutcome.cancelled,
      );
      await placeCardOrder();

      expect(cubit.state.status, CheckoutStatus.payment);
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.cancelled);
    });

    test('payment backend down is unavailable, order kept', () async {
      await setUpSignedIn(
        paymentFailure: const PaymentUnavailableFailure(),
        paymentStates: [pendingCard],
      );
      await placeCardOrder();

      expect(cubit.state.status, CheckoutStatus.payment);
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.unavailable);
      expect(cubit.state.failure, const PaymentUnavailableFailure());
      expect(cubit.state.order, isNotNull);
      expect(paymentGateway.payCalls, 0);
    });

    test('leaving a failed payment restores the cart once', () async {
      await setUpSignedIn(
        paymentStates: [failedCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
      );
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.failed);
      // The server-side restore puts the line back; the fake
      // cart mirrors what the refresh then reads.
      cartRepository.lines = [FakeCartRepository.sampleLine];

      final failure = await cubit.leavePayment();

      expect(failure, isNull);
      expect(checkoutRepository.abandonCalls, 1);
      expect(
        checkoutRepository.lastAbandonedOrderId,
        '9f2c1a4b-1111-2222-3333-444455556666',
      );
      expect(cartCubit.state.lines, isNotEmpty);
      expect(cubit.state.leavingPayment, isFalse);
    });

    test('double leave taps join one restore', () async {
      await setUpSignedIn(
        paymentStates: [pendingCard],
        gatewayOutcome: PaymentGatewayOutcome.cancelled,
      );
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.cancelled);

      final results = await Future.wait([
        cubit.leavePayment(),
        cubit.leavePayment(),
      ]);

      expect(results, [null, null]);
      expect(checkoutRepository.abandonCalls, 1);
    });

    test('leaving an unavailable payment restores the cart', () async {
      await setUpSignedIn(
        paymentFailure: const PaymentUnavailableFailure(),
        paymentStates: [pendingCard],
      );
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.unavailable);

      expect(await cubit.leavePayment(), isNull);
      expect(checkoutRepository.abandonCalls, 1);
    });

    test('pending payment never cancels on leave', () async {
      await setUpSignedIn(paymentStates: [pendingCard]);
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.pending);

      expect(await cubit.leavePayment(), const PaymentStillConfirmingFailure());
      expect(checkoutRepository.abandonCalls, 0);

      // Leaving anyway after the warning cancels nothing.
      expect(await cubit.leavePayment(forcePendingLeave: true), isNull);
      expect(checkoutRepository.abandonCalls, 0);
      expect(cubit.state.status, CheckoutStatus.payment);
    });

    test('a restore failure stays on the result screen', () async {
      await setUpSignedIn(
        paymentStates: [failedCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
        abandonFailure: const ServerFailure(),
      );
      await placeCardOrder();

      expect(await cubit.leavePayment(), const ServerFailure());
      expect(cubit.state.status, CheckoutStatus.payment);
      expect(cubit.state.leavingPayment, isFalse);
      expect(cubit.state.failure, const ServerFailure());
    });

    test('already paid while leaving shows success, cart stays '
        'empty', () async {
      await setUpSignedIn(
        paymentStates: [failedCard, paidCard],
        gatewayOutcome: PaymentGatewayOutcome.failure,
        abandonFailure: const PaymentAlreadyPaidFailure(),
      );
      await placeCardOrder();
      expect(cubit.state.paymentPhase, CheckoutPaymentPhase.failed);

      final failure = await cubit.leavePayment();

      expect(failure, const PaymentAlreadyPaidFailure());
      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.paidOnline, isTrue);
      expect(cartCubit.state.lines, isEmpty);
    });

    test('paid success leaves without touching the cart', () async {
      await setUpSignedIn(paymentStates: [pendingCard, paidCard]);
      await placeCardOrder();
      expect(cubit.state.status, CheckoutStatus.success);

      expect(await cubit.leavePayment(), isNull);
      expect(checkoutRepository.abandonCalls, 0);
      expect(cartCubit.state.lines, isEmpty);
    });

    test('wallet records the wallet method on the order', () async {
      await setUpSignedIn(
        paymentStates: [
          const OrderPayment(
            status: OrderPaymentStatus.paid,
            method: CheckoutPaymentMethod.wallet,
            amount: 55050,
          ),
        ],
      );
      await cubit.load();
      cubit.selectPaymentMethod(CheckoutPaymentMethod.wallet);
      cartRepository.lines = const [];
      await cubit.placeOrder(draft);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(checkoutRepository.lastPlacedMethod, CheckoutPaymentMethod.wallet);
      expect(cubit.state.status, CheckoutStatus.success);
      expect(cubit.state.paidOnline, isTrue);
    });
  });
}
