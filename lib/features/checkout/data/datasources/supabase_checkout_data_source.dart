import 'package:matjary/features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'package:matjary/features/checkout/data/models/checkout_models.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [CheckoutRemoteDataSource] on Supabase: `shipping_rates`
/// (public read), `addresses` (own rows only) and the
/// `place_order` RPC.
///
/// Only the publishable key ever reaches this client; row level
/// security exposes each user to their own addresses only.
/// Writes carry `user_id` explicitly — the column has no
/// default and the RLS `with check` rejects a row without it,
/// the same rule the wishlist and cart hit.
///
/// The RPC signature and the error codes were read from
/// `supabase/migrations/20261209190003_rpcs.sql` and confirmed
/// against the live project (2026-12-13): 27 active governorate
/// rates, and `place_order(p_address_id uuid,
/// p_payment_method payment_method, p_promo_code text,
/// p_notes text)` returning the order uuid. The app sends no
/// prices or totals — the RPC recomputes everything inside its
/// transaction.
class SupabaseCheckoutDataSource implements CheckoutRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _rateColumns =
      'governorate_code, name_ar, name_en, fee, '
      'min_delivery_days, max_delivery_days';

  static const String _addressColumns =
      'id, label, is_default, recipient_name, phone, governorate_code, '
      'city, street, building, floor, apartment, notes, latitude, '
      'longitude';

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const CheckoutNotSignedInException();
    return userId;
  }

  @override
  Future<List<ShippingRate>> fetchShippingRates() async {
    final rows = await _client
        .from('shipping_rates')
        .select(_rateColumns)
        .eq('is_active', true)
        // Cheapest first puts Cairo/Giza at the top of the
        // picker, where most customers are; the code breaks
        // ties so the order never shuffles between loads.
        .order('fee')
        .order('governorate_code');
    return rows.map(shippingRateFromRow).toList();
  }

  @override
  Future<DeliveryAddress?> fetchSavedAddress() async {
    final addresses = await fetchAddresses();
    return addresses.isEmpty ? null : addresses.first;
  }

  @override
  Future<List<DeliveryAddress>> fetchAddresses() async {
    final userId = _userId;
    final rows = await _client
        .from('addresses')
        .select(_addressColumns)
        .eq('user_id', userId)
        // The default address first, then the freshest edit.
        .order('is_default', ascending: false)
        .order('updated_at', ascending: false);
    return rows.map(deliveryAddressFromRow).toList();
  }

  @override
  Future<DeliveryAddress> saveAddress(DeliveryAddress address) async {
    final userId = _userId;
    final values = deliveryAddressToRow(address);
    final id = address.id;
    if (id != null) {
      if (address.isDefault) await _clearDefault(userId, exceptId: id);
      final row = await _client
          .from('addresses')
          .update({...values, 'is_default': address.isDefault})
          .eq('id', id)
          .eq('user_id', userId)
          .select(_addressColumns)
          .maybeSingle();
      if (row != null) return deliveryAddressFromRow(row);
      // The saved row vanished (deleted elsewhere): fall
      // through and insert it fresh instead of failing the
      // checkout or the edit over a stale id.
    }
    // A new address is its own row — it never overwrites the
    // default in place. It becomes the default only when the
    // customer asked, or when it is the account's first
    // address, so checkout always has one to pre-select.
    var makeDefault = address.isDefault;
    if (!makeDefault) {
      final existing = await _client
          .from('addresses')
          .select('id')
          .eq('user_id', userId)
          .limit(1);
      makeDefault = existing.isEmpty;
    }
    if (makeDefault) await _clearDefault(userId);
    final row = await _client
        .from('addresses')
        .insert({...values, 'user_id': userId, 'is_default': makeDefault})
        .select(_addressColumns)
        .single();
    return deliveryAddressFromRow(row);
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    final userId = _userId;
    final deleted = await _client
        .from('addresses')
        .delete()
        .eq('id', addressId)
        .eq('user_id', userId)
        .select('is_default')
        .maybeSingle();
    if (deleted == null) throw const AddressNotFoundException();
    if (deleted['is_default'] != true) return;
    // The default is gone: promote the most recently updated
    // remaining address so the account keeps a default.
    final next = await _client
        .from('addresses')
        .select('id')
        .eq('user_id', userId)
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (next == null) return;
    await _client
        .from('addresses')
        .update({'is_default': true})
        .eq('id', next['id'] as String)
        .eq('user_id', userId);
  }

  @override
  Future<void> setDefaultAddress(String addressId) async {
    final userId = _userId;
    // One default per user is a unique index, so clear the
    // current default before setting the new one.
    await _clearDefault(userId, exceptId: addressId);
    final row = await _client
        .from('addresses')
        .update({'is_default': true})
        .eq('id', addressId)
        .eq('user_id', userId)
        .select('id')
        .maybeSingle();
    if (row == null) throw const AddressNotFoundException();
  }

  /// Clears the account's default flag (optionally sparing one
  /// row) ahead of setting a new default.
  Future<void> _clearDefault(String userId, {String? exceptId}) async {
    var query = _client
        .from('addresses')
        .update({'is_default': false})
        .eq('user_id', userId)
        .eq('is_default', true);
    if (exceptId != null) query = query.neq('id', exceptId);
    await query;
  }

  @override
  Future<PlacedOrder> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  }) async {
    // The RPC raises `matjary:not_authenticated` for guests;
    // check the session first so the repository maps it to a
    // session-expired failure instead of a server error.
    _userId;
    try {
      final orderId = await _client.rpc<String>(
        'place_order',
        params: {
          'p_address_id': addressId,
          'p_payment_method': method.dbValue,
          'p_promo_code': promoCode,
          'p_notes': null,
        },
      );
      return PlacedOrder(id: orderId);
    } on supabase.PostgrestException catch (error) {
      final code = _placeOrderCode(error);
      if (code != null) throw PlaceOrderException(code);
      rethrow;
    }
  }

  @override
  Future<PaymentSession> createPaymentSession(String orderId) async {
    _userId;
    try {
      final response = await _client.functions.invoke(
        'paymob-create-intention',
        body: {'order_id': orderId},
      );
      final data = response.data;
      final session = data is Map
          ? paymentSessionFromJson(Map<String, dynamic>.from(data))
          : null;
      if (session == null) {
        throw const PaymentSessionException('invalid_response');
      }
      return session;
    } on supabase.FunctionException catch (error) {
      throw PaymentSessionException(_functionErrorCode(error));
    }
  }

  @override
  Future<OrderPayment?> fetchPaymentState(String orderId) async {
    _userId;
    // RLS exposes only the caller's payments; the latest
    // attempt is the one the result screen reports. Attempts
    // are separate transactions seconds apart, so created_at
    // ordering is unambiguous (id is a random uuid and cannot
    // break ties by insertion order).
    final row = await _client
        .from('payments')
        .select('status, method, amount')
        .eq('order_id', orderId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : orderPaymentFromRow(row);
  }

  @override
  Future<bool> abandonUnpaidOrder(String orderId) async {
    _userId;
    try {
      return await _client.rpc<bool>(
        'abandon_unpaid_order',
        params: {'p_order_id': orderId},
      );
    } on supabase.PostgrestException catch (error) {
      final code = _placeOrderCode(error);
      if (code != null) throw PlaceOrderException(code);
      rethrow;
    }
  }

  /// The stable `error` code the Edge Function answered with,
  /// or a generic provider code when it sent none.
  String _functionErrorCode(supabase.FunctionException error) {
    final details = error.details;
    if (details is Map) {
      final code = details['error'];
      if (code is String && code.isNotEmpty) return code;
    }
    return 'provider_error';
  }

  /// The stable code inside a `matjary:<code>` RPC error, from
  /// whichever field PostgREST carried it in.
  String? _placeOrderCode(supabase.PostgrestException error) {
    for (final text in [error.message, error.details, error.hint]) {
      if (text is! String) continue;
      final match = RegExp('matjary:([a-z_]+)').firstMatch(text);
      if (match != null) return match.group(1);
    }
    return null;
  }
}
