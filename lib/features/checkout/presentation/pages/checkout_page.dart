import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/back_to_home_scope.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';
import 'package:matjary/core/widgets/matjary_logo.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';
import 'package:matjary/features/checkout/data/services/geolocator_current_location_service.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_state.dart';
import 'package:matjary/features/checkout/presentation/pages/checkout_address_edit_page.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_card.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_form.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';

/// The checkout screen, outside the shell like product details:
/// a saved delivery address to pick (the default pre-selected)
/// or a new one to add with a map pin, the governorate
/// shipping fee, payment, and the order summary. Confirming
/// saves a new address as its own row — never overwriting a
/// saved one — and places the order through the `place_order`
/// RPC, which recomputes every amount server-side; the totals
/// here are display only. The profile stays the source of
/// truth for the recipient name and phone: a new address
/// pre-fills from it, and a saved address is shown and ordered
/// with the account's current name and phone.
///
/// Guests never reach this screen (the router sends them to
/// sign-in with a return location), and an empty cart gets its
/// own state instead of a form that cannot be submitted.
/// Paying online hands over to the payment result screen,
/// which only calls the order paid once the Paymob webhook
/// has settled it in the backend. The success screen leads
/// into live order tracking.
class CheckoutPage extends StatefulWidget {
  const new({
    this.mapPickerBuilder = buildOsmAddressMapPicker,
    this.locationService = const GeolocatorCurrentLocationService(),
    super.key,
  });

  /// The map behind the pin picker. Injectable so tests stand
  /// a fake in for the real tiles.
  final AddressMapPickerBuilder mapPickerBuilder;

  /// Behind the map's my-location button. Injectable so tests
  /// fake the GPS/permission flow.
  final CurrentLocationService locationService;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final GlobalKey<AddressFormState> _addressFormKey =
      GlobalKey<AddressFormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<CheckoutCubit>().load());
    });
  }

  Future<void> _placeOrder(CheckoutState state) async {
    final l10n = context.l10n;
    final DeliveryAddress address;
    if (state.usingNewAddress) {
      final form = _addressFormKey.currentState;
      if (form == null || !form.validate()) return;
      if (!form.pinDropped) {
        showAppSnackBar(
          context,
          message: l10n.checkoutMapPinRequired,
          kind: AppSnackBarKind.error,
        );
        return;
      }
      address = form.buildAddress();
    } else {
      final selected = state.selectedAddress;
      if (selected == null) return;
      if (!state.pinDropped) {
        // A saved address without a pin: the map below asks
        // for one before the order can go through.
        showAppSnackBar(
          context,
          message: l10n.checkoutMapPinRequired,
          kind: AppSnackBarKind.error,
        );
        return;
      }
      final profile = context.read<AuthCubit>().state.profile;
      address = selected.copyWith(
        recipientName: _firstNonEmpty(
          profile?.fullName,
          selected.recipientName,
        ),
        phone: _firstNonEmpty(profile?.phone, selected.phone),
        latitude: state.latitude,
        longitude: state.longitude,
      );
    }
    final failure = await context.read<CheckoutCubit>().placeOrder(address);
    if (!mounted || failure == null) return;
    // An empty cart swaps the whole screen to its empty state;
    // a snackbar over it would only repeat the message.
    if (context.read<CheckoutCubit>().state.status == CheckoutStatus.empty) {
      return;
    }
    showAppSnackBar(
      context,
      message: failure.localized(l10n),
      kind: AppSnackBarKind.error,
    );
  }

  static String _firstNonEmpty(String? preferred, String fallback) {
    final value = preferred?.trim() ?? '';
    return value.isNotEmpty ? value : fallback;
  }

  /// Leaving the payment result screen. A still-confirming
  /// payment warns first: leaving then cancels nothing and
  /// restores no cart, because the webhook may still settle
  /// it. Definitively unpaid attempts restore the cart in
  /// the cubit before navigation; a failure (or a payment
  /// discovered paid) stays on this screen.
  Future<void> _leavePayment(String route) async {
    final cubit = context.read<CheckoutCubit>();
    var forcePendingLeave = false;
    if (cubit.state.paymentPhase == CheckoutPaymentPhase.pending) {
      final l10n = context.l10n;
      forcePendingLeave = await showGlassConfirmDialog(
        context,
        title: l10n.paymentLeavePendingTitle,
        body: l10n.paymentLeavePendingBody,
        confirmLabel: l10n.paymentLeaveAnyway,
        dismissLabel: l10n.paymentStay,
        confirmIsPrimary: false,
      );
      if (!forcePendingLeave || !mounted) return;
    }
    final failure = await cubit.leavePayment(
      forcePendingLeave: forcePendingLeave,
    );
    if (!mounted) return;
    // A late webhook paid the order while leaving: the
    // success screen is already showing; do not navigate.
    if (cubit.state.status == CheckoutStatus.success) return;
    if (failure != null) {
      showAppSnackBar(
        context,
        message: failure.localized(context.l10n),
        kind: AppSnackBarKind.error,
      );
      return;
    }
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      builder: (context, state) {
        final body = switch (state.status) {
          CheckoutStatus.loading => const _CheckoutLoading(),
          CheckoutStatus.error => _CheckoutMessage(
            icon: Icons.cloud_off_outlined,
            title: l10n.checkoutLoadErrorTitle,
            body: state.failure?.localized(l10n) ?? l10n.failureUnexpected,
            actionLabel: l10n.retry,
            onAction: () => unawaited(context.read<CheckoutCubit>().load()),
          ),
          CheckoutStatus.empty => _CheckoutMessage(
            icon: Icons.shopping_bag_outlined,
            title: l10n.checkoutEmptyTitle,
            body: l10n.checkoutEmptyBody,
            actionLabel: l10n.cartBrowseProducts,
            onAction: () => context.go(AppRoutes.catalog),
          ),
          CheckoutStatus.payment => _CheckoutPayment(
            state: state,
            onLeave: (route) => unawaited(_leavePayment(route)),
          ),
          CheckoutStatus.success => _CheckoutSuccess(state: state),
          CheckoutStatus.ready => _CheckoutForm(
            state: state,
            addressFormKey: _addressFormKey,
            mapPickerBuilder: widget.mapPickerBuilder,
            locationService: widget.locationService,
            onPlaceOrder: () => unawaited(_placeOrder(state)),
          ),
        };
        // Back behavior per status. The payment result
        // follows the same rule as continue/home: restore
        // the cart first (or warn while still confirming),
        // never just pop away from an unpaid order. The
        // success screen goes home: the order is placed and
        // the cart is empty, so popping back to it (or, with
        // no stack, out of the app) helps nobody. Every
        // other status pops normally, or goes home when a
        // guard return left nothing under checkout.
        final scopedBody = switch (state.status) {
          CheckoutStatus.payment => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) unawaited(_leavePayment(AppRoutes.cart));
            },
            child: body,
          ),
          CheckoutStatus.success => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) context.go(AppRoutes.home);
            },
            child: body,
          ),
          _ => BackToHomeScope(child: body),
        };
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.checkoutTitle),
            // The app-bar back follows Android back: home
            // from success, home with no stack, and the
            // default pop (intercepted by the leave rule)
            // on the payment result.
            leading: switch (state.status) {
              CheckoutStatus.success => IconButton(
                tooltip: l10n.back,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go(AppRoutes.home),
              ),
              CheckoutStatus.payment => null,
              _ =>
                Navigator.of(context).canPop()
                    ? null
                    : IconButton(
                        tooltip: l10n.back,
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => context.go(AppRoutes.home),
                      ),
            },
          ),
          body: scopedBody,
        );
      },
    );
  }
}

/// The ready form: address, map pin, payment, items and the
/// summary, with the payable total and confirm button pinned
/// under the scroll like the cart summary.
class _CheckoutForm extends StatelessWidget {
  const new({
    required this.state,
    required this.addressFormKey,
    required this.mapPickerBuilder,
    required this.locationService,
    required this.onPlaceOrder,
  });

  final CheckoutState state;
  final GlobalKey<AddressFormState> addressFormKey;
  final AddressMapPickerBuilder mapPickerBuilder;
  final CurrentLocationService locationService;
  final VoidCallback onPlaceOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, cart) {
        final totals = state.totalsFor(cart.totals);
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSpacing.s8,
                  AppSpacing.screen,
                  AppSpacing.s24,
                ),
                children: [
                  _SectionTitle(l10n.checkoutAddressTitle),
                  const SizedBox(height: AppSpacing.s12),
                  _AddressSection(
                    state: state,
                    addressFormKey: addressFormKey,
                    mapPickerBuilder: mapPickerBuilder,
                    locationService: locationService,
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  _SectionTitle(l10n.checkoutPaymentTitle),
                  const SizedBox(height: AppSpacing.s12),
                  _PaymentMethodCard(
                    icon: Icons.payments_outlined,
                    title: l10n.checkoutCashOnDelivery,
                    body: l10n.checkoutCashOnDeliveryBody,
                    selected:
                        state.paymentMethod ==
                        CheckoutPaymentMethod.cashOnDelivery,
                    onTap: state.placing
                        ? null
                        : () =>
                              context.read<CheckoutCubit>().selectPaymentMethod(
                                CheckoutPaymentMethod.cashOnDelivery,
                              ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  _PaymentMethodCard(
                    icon: Icons.credit_card_outlined,
                    title: l10n.checkoutPayCard,
                    body: l10n.checkoutPayCardBody,
                    selected: state.paymentMethod == CheckoutPaymentMethod.card,
                    onTap: state.placing
                        ? null
                        : () => context
                              .read<CheckoutCubit>()
                              .selectPaymentMethod(CheckoutPaymentMethod.card),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  _PaymentMethodCard(
                    icon: Icons.account_balance_wallet_outlined,
                    title: l10n.checkoutPayWallet,
                    body: l10n.checkoutPayWalletBody,
                    selected:
                        state.paymentMethod == CheckoutPaymentMethod.wallet,
                    onTap: state.placing
                        ? null
                        : () =>
                              context.read<CheckoutCubit>().selectPaymentMethod(
                                CheckoutPaymentMethod.wallet,
                              ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  _SectionTitle(l10n.checkoutItemsTitle),
                  const SizedBox(height: AppSpacing.s12),
                  for (final line in cart.lines)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: AppSpacing.s8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${line.product.nameFor(isArabic: isArabic)}'
                              ' × ${line.quantity}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                formatEgpPrice(line.lineTotal, l10n),
                                softWrap: false,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.s16),
                  _SectionTitle(l10n.checkoutSummaryTitle),
                  const SizedBox(height: AppSpacing.s4),
                  _SummaryRow(
                    label: l10n.cartSubtotal,
                    value: formatEgpPrice(totals.subtotal, l10n),
                  ),
                  if (cart.promo != null)
                    _SummaryRow(
                      label: '${l10n.cartDiscount} (${cart.promo!.code})',
                      value: '- ${formatEgpPrice(totals.discountAmount, l10n)}',
                      valueColor: context.colors.textAccent,
                    ),
                  _SummaryRow(
                    label: l10n.checkoutShipping,
                    value: formatEgpPrice(totals.shippingFee, l10n),
                  ),
                ],
              ),
            ),
            _PlaceOrderBar(
              total: totals.total,
              placing: state.placing,
              payOnline: state.paymentMethod.isPaymob,
              onPlaceOrder: onPlaceOrder,
            ),
          ],
        );
      },
    );
  }
}

/// The address choice: saved addresses as selectable cards
/// (default pre-selected, each with an edit button that
/// updates the same saved row) plus "add a new address", which
/// opens the shared address form pre-filled with the account's
/// name and phone. A saved address without a pin asks for one
/// on the map before the order can be placed.
class _AddressSection extends StatelessWidget {
  const new({
    required this.state,
    required this.addressFormKey,
    required this.mapPickerBuilder,
    required this.locationService,
  });

  final CheckoutState state;
  final GlobalKey<AddressFormState> addressFormKey;
  final AddressMapPickerBuilder mapPickerBuilder;
  final CurrentLocationService locationService;

  /// Opens the editor for one saved address. Saving updates
  /// the same row and selects it (the cubit follows its
  /// governorate fee); backing out changes nothing.
  Future<void> _editAddress(
    BuildContext context,
    DeliveryAddress address,
  ) async {
    final cubit = context.read<CheckoutCubit>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => BlocProvider.value(
          value: cubit,
          child: CheckoutAddressEditPage(
            address: address,
            rates: state.rates,
            mapPickerBuilder: mapPickerBuilder,
            locationService: locationService,
          ),
        ),
      ),
    );
    if (saved == true && context.mounted) {
      showAppSnackBar(
        context,
        message: context.l10n.addressesSaved,
        kind: AppSnackBarKind.success,
      );
    }
  }

  String _governorateName(BuildContext context, DeliveryAddress address) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    for (final rate in state.rates) {
      if (rate.governorateCode == address.governorateCode) {
        return rate.nameFor(isArabic: isArabic);
      }
    }
    return address.governorateCode;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final profile = context.watch<AuthCubit>().state.profile;
    final profileName = profile?.fullName?.trim() ?? '';
    final profilePhone = profile?.phone?.trim() ?? '';
    final selected = state.selectedAddress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.addresses.isNotEmpty) ...[
          Text(
            l10n.checkoutSavedAddresses,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.s12),
          for (final address in state.addresses) ...[
            AddressCard(
              address: address,
              governorateName: _governorateName(context, address),
              selected:
                  !state.addingNewAddress &&
                  address.id == state.selectedAddressId,
              recipientName: profileName.isEmpty ? null : profileName,
              phone: profilePhone.isEmpty ? null : profilePhone,
              onTap: state.placing || address.id == null
                  ? null
                  : () => context.read<CheckoutCubit>().selectAddress(
                      address.id!,
                    ),
              onEdit: state.placing || address.id == null
                  ? null
                  : () => unawaited(_editAddress(context, address)),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          if (profileName.isNotEmpty || profilePhone.isNotEmpty) ...[
            Text(
              l10n.checkoutAddressFromProfile,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          _PaymentMethodCard(
            icon: Icons.add_location_alt_outlined,
            title: l10n.checkoutUseNewAddress,
            body: '',
            selected: state.addingNewAddress,
            onTap: state.placing
                ? null
                : () => context.read<CheckoutCubit>().startNewAddress(),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
        if (state.usingNewAddress)
          AddressForm(
            key: addressFormKey,
            rates: state.rates,
            initialName: profileName,
            initialPhone: profilePhone,
            initialGovernorateCode: state.governorateCode,
            showDefaultToggle: state.addresses.isNotEmpty,
            enabled: !state.placing,
            mapPickerBuilder: mapPickerBuilder,
            locationService: locationService,
            onGovernorateChanged: (code) =>
                context.read<CheckoutCubit>().selectGovernorate(code),
            onPinMoved: (pin) => context.read<CheckoutCubit>().pinMoved(
              pin.latitude,
              pin.longitude,
            ),
          )
        else if (selected != null && !selected.hasPin) ...[
          Text(
            l10n.checkoutMapTitle,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.checkoutMapHint,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s12),
          mapPickerBuilder(
            context,
            initialPin: null,
            onPinMoved: (pin) => context.read<CheckoutCubit>().pinMoved(
              pin.latitude,
              pin.longitude,
            ),
            locationService: locationService,
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return EntranceAnimation(
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// One selectable payment method: cash on delivery, or
/// Paymob by card or mobile wallet. The picked card carries
/// the primary border and check, like the selected variant
/// on product details; the rest stay quiet.
class _PaymentMethodCard extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected
                    ? colors.primary
                    : colors.outline.withValues(alpha: 0.24),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: selected ? colors.textAccent : colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        body,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: selected ? colors.textAccent : colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const new({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacing.s8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                softWrap: false,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w700, color: valueColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The pinned bottom bar: the payable total and the confirm
/// button. While the order is placing the button shows a
/// spinner and stays inert, so it cannot be double-tapped.
class _PlaceOrderBar extends StatelessWidget {
  const new({
    required this.total,
    required this.placing,
    required this.payOnline,
    required this.onPlaceOrder,
  });

  final double total;
  final bool placing;

  /// Online payment is picked: the total is paid now through
  /// Paymob, not in cash on delivery, and the bar says so.
  final bool payOnline;
  final VoidCallback onPlaceOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.s16,
        AppSpacing.screen,
        AppSpacing.s16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outline.withValues(alpha: 0.16)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  payOnline ? l10n.checkoutTotal : l10n.checkoutTotalToPay,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    formatEgpPrice(total, l10n),
                    softWrap: false,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: placing ? null : onPlaceOrder,
              child: placing
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Flexible(
                          child: Text(
                            l10n.checkoutPlacingOrder,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  : Text(l10n.checkoutPlaceOrder),
            ),
          ),
        ],
      ),
    );
  }
}

/// The placed order: confirmation, the short order number and
/// what to pay on delivery, with live tracking as the main
/// next step and ways back into the store.
class _CheckoutSuccess extends StatelessWidget {
  const new({required this.state});

  final CheckoutState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MatjaryLogo(size: 64),
            const SizedBox(height: AppSpacing.s20),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline,
                size: 44,
                color: colors.textAccent,
              ),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              l10n.checkoutSuccessTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.s8),
            if (state.order != null)
              Text(
                l10n.checkoutOrderNumber(state.order!.shortId),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              state.paidOnline
                  ? l10n.paymentPaidBody(
                      formatEgpPrice(state.paidTotal ?? 0, l10n),
                    )
                  : l10n.checkoutSuccessBody(
                      formatEgpPrice(state.paidTotal ?? 0, l10n),
                    ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s24),
            if (state.order != null) ...[
              FilledButton.icon(
                onPressed: () =>
                    context.go(AppRoutes.orderLocation(state.order!.id)),
                icon: const Icon(Icons.delivery_dining_outlined),
                label: Text(l10n.ordersTrack),
              ),
              const SizedBox(height: AppSpacing.s8),
            ],
            OutlinedButton(
              onPressed: () => context.go(AppRoutes.catalog),
              child: Text(l10n.checkoutContinueShopping),
            ),
            const SizedBox(height: AppSpacing.s8),
            TextButton(
              onPressed: () => context.go(AppRoutes.home),
              child: Text(l10n.backToHome),
            ),
          ],
        ),
      ),
    );
  }
}

/// The online payment result: opening Paymob, verifying with
/// the backend, and the honest end states. The order is only
/// ever shown as paid from the success status, which the
/// cubit reaches from the webhook-written `payments` row —
/// never from the payment screen's own claim. Failed,
/// cancelled and unavailable attempts retry payment for the
/// same saved order; a still-pending one checks again first.
class _CheckoutPayment extends StatelessWidget {
  const new({required this.state, required this.onLeave});

  final CheckoutState state;

  /// Leaves to a route through the page's leave rule (cart
  /// restore / pending warning), never a bare navigation.
  final void Function(String route) onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final phase = state.paymentPhase;
    final leaving = state.leavingPayment;
    final busy =
        phase == CheckoutPaymentPhase.opening ||
        phase == CheckoutPaymentPhase.verifying ||
        leaving;
    final (icon, title, body) = switch (phase) {
      CheckoutPaymentPhase.opening => (
        Icons.lock_outline,
        l10n.paymentOpeningTitle,
        l10n.paymentOpeningBody,
      ),
      CheckoutPaymentPhase.verifying => (
        Icons.hourglass_top_outlined,
        l10n.paymentVerifyingTitle,
        l10n.paymentVerifyingBody,
      ),
      CheckoutPaymentPhase.failed => (
        Icons.error_outline,
        l10n.paymentFailedTitle,
        l10n.paymentFailedBody,
      ),
      CheckoutPaymentPhase.cancelled => (
        Icons.cancel_outlined,
        l10n.paymentCancelledTitle,
        l10n.paymentCancelledBody,
      ),
      CheckoutPaymentPhase.pending => (
        Icons.schedule_outlined,
        l10n.paymentPendingTitle,
        l10n.paymentPendingBody,
      ),
      CheckoutPaymentPhase.unavailable => (
        Icons.cloud_off_outlined,
        l10n.paymentUnavailableTitle,
        state.failure?.localized(l10n) ?? l10n.failurePaymentUnavailable,
      ),
    };
    final (shownTitle, shownBody) = leaving
        ? (l10n.paymentRestoringCart, body)
        : (title, body);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: busy
                  ? const Padding(
                      padding: EdgeInsetsDirectional.all(AppSpacing.s24),
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : Icon(icon, size: 40, color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              shownTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (state.order != null) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.checkoutOrderNumber(state.order!.shortId),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: AppSpacing.s8),
            Text(
              shownBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.textSecondary),
            ),
            if (!busy) ...[
              const SizedBox(height: AppSpacing.s24),
              if (phase == CheckoutPaymentPhase.pending) ...[
                FilledButton(
                  onPressed: () => unawaited(
                    context.read<CheckoutCubit>().checkPaymentAgain(),
                  ),
                  child: Text(l10n.paymentCheckAgain),
                ),
                const SizedBox(height: AppSpacing.s8),
                OutlinedButton(
                  onPressed: () =>
                      unawaited(context.read<CheckoutCubit>().retryPayment()),
                  child: Text(l10n.paymentRetry),
                ),
              ] else
                FilledButton(
                  onPressed: () =>
                      unawaited(context.read<CheckoutCubit>().retryPayment()),
                  child: Text(l10n.paymentRetry),
                ),
              const SizedBox(height: AppSpacing.s8),
              TextButton(
                onPressed: () => onLeave(AppRoutes.catalog),
                child: Text(l10n.checkoutContinueShopping),
              ),
              TextButton(
                onPressed: () => onLeave(AppRoutes.home),
                child: Text(l10n.backToHome),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Skeleton in the shape of the form, so the layout does not
/// jump when the rates and saved address arrive.
class _CheckoutLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget block({required double height}) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      );
    }

    return Semantics(
      label: context.l10n.checkoutLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
          children: [
            block(height: 24),
            const SizedBox(height: AppSpacing.s16),
            block(height: 56),
            const SizedBox(height: AppSpacing.s12),
            block(height: 56),
            const SizedBox(height: AppSpacing.s12),
            block(height: 56),
            const SizedBox(height: AppSpacing.s24),
            block(height: 240),
            const SizedBox(height: AppSpacing.s24),
            block(height: 80),
          ],
        ),
      ),
    );
  }
}

/// One centered message for the empty and error states, in the
/// same quiet language as the cart's.
class _CheckoutMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final actionLabel = this.actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.textSecondary),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpacing.s20),
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
