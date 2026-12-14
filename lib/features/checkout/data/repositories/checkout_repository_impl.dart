import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';

/// [CheckoutRepository] over a [CheckoutRemoteDataSource],
/// mapping every backend error to a typed [Failure].
///
/// The `place_order` RPC codes map one-to-one to failures the
/// checkout screen explains; anything unrecognized falls back
/// to the shared catalog mapping, and the raw backend message
/// never reaches the UI.
///
/// A `null` data source means the app was run without its
/// Supabase defines: checkout reports [ConfigurationFailure]
/// and the screen shows it with a retry instead of crashing.
class CheckoutRepositoryImpl implements CheckoutRepository {
  new(this._dataSource);

  final CheckoutRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, List<ShippingRate>>> fetchShippingRates() {
    return _guard((dataSource) => dataSource.fetchShippingRates());
  }

  @override
  Future<Either<Failure, DeliveryAddress?>> fetchSavedAddress() {
    return _guard((dataSource) => dataSource.fetchSavedAddress());
  }

  @override
  Future<Either<Failure, List<DeliveryAddress>>> fetchAddresses() {
    return _guard((dataSource) => dataSource.fetchAddresses());
  }

  @override
  Future<Either<Failure, DeliveryAddress>> saveAddress(
    DeliveryAddress address,
  ) {
    return _guard((dataSource) => dataSource.saveAddress(address));
  }

  @override
  Future<Either<Failure, void>> deleteAddress(String addressId) {
    return _guard((dataSource) => dataSource.deleteAddress(addressId));
  }

  @override
  Future<Either<Failure, void>> setDefaultAddress(String addressId) {
    return _guard((dataSource) => dataSource.setDefaultAddress(addressId));
  }

  @override
  Future<Either<Failure, PlacedOrder>> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  }) {
    return _guard(
      (dataSource) => dataSource.placeOrder(
        addressId: addressId,
        method: method,
        promoCode: promoCode,
      ),
    );
  }

  @override
  Future<Either<Failure, PaymentSession>> createPaymentSession(String orderId) {
    return _guard((dataSource) => dataSource.createPaymentSession(orderId));
  }

  @override
  Future<Either<Failure, OrderPayment?>> fetchPaymentState(String orderId) {
    return _guard((dataSource) => dataSource.fetchPaymentState(orderId));
  }

  @override
  Future<Either<Failure, bool>> abandonUnpaidOrder(String orderId) {
    return _guard((dataSource) => dataSource.abandonUnpaidOrder(orderId));
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(CheckoutRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on CheckoutNotSignedInException {
      return const Left(SessionExpiredFailure());
    } on AddressNotFoundException {
      return const Left(AddressNotFoundFailure());
    } on PlaceOrderException catch (error) {
      return Left(mapPlaceOrderCode(error.code));
    } on PaymentSessionException catch (error) {
      return Left(mapPaymentSessionCode(error.code));
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}

/// The failure for one stable `place_order` error code (see
/// `supabase/migrations/20261209190003_rpcs.sql`). Codes with
/// no checkout-specific explanation stay a server failure.
Failure mapPlaceOrderCode(String code) {
  return switch (code) {
    'not_authenticated' => const SessionExpiredFailure(),
    'address_not_found' => const AddressNotFoundFailure(),
    'cart_empty' => const EmptyCartFailure(),
    'insufficient_stock' => const InsufficientStockFailure(),
    'product_unavailable' ||
    'invalid_variant' ||
    'invalid_price' => const ProductUnavailableFailure(),
    'invalid_promo_code' => const InvalidPromoFailure(),
    'shipping_unavailable' => const ShippingUnavailableFailure(),
    'order_already_paid' => const PaymentAlreadyPaidFailure(),
    'order_not_found' => const NotFoundFailure(),
    _ => const ServerFailure(),
  };
}

/// The failure for one payment Edge Function error code. A
/// missing session and a vanished order explain themselves;
/// configuration and provider problems share the honest
/// "online payment is not available right now" message, and
/// the order stays saved for a retry.
Failure mapPaymentSessionCode(String code) {
  return switch (code) {
    'not_authenticated' => const SessionExpiredFailure(),
    'order_not_found' => const NotFoundFailure(),
    _ => const PaymentUnavailableFailure(),
  };
}
