import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/data/datasources/cart_remote_data_source.dart';
import 'package:matjary/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';

import '../../helpers/fake_cart_repository.dart';

class _FakeCartDataSource implements CartRemoteDataSource {
  List<CartLine> lines = [FakeCartRepository.sampleLine];

  bool throwError = false;
  bool signedIn = true;

  @override
  Future<List<CartLine>> fetchCart() async {
    _throwIfNeeded();
    return List.of(lines);
  }

  @override
  Future<void> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  }) async {
    _throwIfNeeded();
  }

  @override
  Future<void> updateQuantity(String lineId, int quantity) async {
    _throwIfNeeded();
  }

  @override
  Future<void> removeFromCart(String lineId) async {
    _throwIfNeeded();
  }

  @override
  Future<PromoValidation> validatePromo(
    String code,
    double subtotal,
  ) async {
    _throwIfNeeded();
    return const PromoValidation(code: 'WELCOME10', discountAmount: 100, isValid: true);
  }

  void _throwIfNeeded() {
    if (!signedIn) throw const CartNotSignedInException();
    if (throwError) throw StateError('boom');
  }
}

void main() {
  group('CartRepositoryImpl', () {
    late _FakeCartDataSource dataSource;
    late CartRepositoryImpl repository;

    setUp(() {
      dataSource = _FakeCartDataSource();
      repository = CartRepositoryImpl(dataSource);
    });

    test('fetchCart returns the lines', () async {
      final result = await repository.fetchCart();

      expect(result.isRight(), isTrue);
      expect(result.getRight().toNullable(), hasLength(1));
    });

    test('no data source reports a configuration failure', () async {
      final unconfigured = CartRepositoryImpl(null);

      expect(
        await unconfigured.fetchCart(),
        const Left<Failure, List<CartLine>>(ConfigurationFailure()),
      );
      expect(
        await unconfigured.validatePromo('WELCOME10', 1000),
        const Left<Failure, PromoValidation>(ConfigurationFailure()),
      );
    });

    test('a missing session reports a session-expired failure', () async {
      dataSource.signedIn = false;

      expect(
        await repository.fetchCart(),
        const Left<Failure, List<CartLine>>(SessionExpiredFailure()),
      );
      expect(
        await repository.addToCart('prod-1'),
        const Left<Failure, Unit>(SessionExpiredFailure()),
      );
    });

    test('backend errors become server failures, never raw errors', () async {
      dataSource.throwError = true;

      final result = await repository.fetchCart();

      expect(result, const Left<Failure, List<CartLine>>(UnexpectedFailure()));
    });

    test('validatePromo returns the RPC result', () async {
      final result = await repository.validatePromo('WELCOME10', 1000);

      expect(result.isRight(), isTrue);
      final promo = result.getRight().toNullable()!;
      expect(promo.isValid, isTrue);
      expect(promo.discountAmount, 100);
    });
  });
}
