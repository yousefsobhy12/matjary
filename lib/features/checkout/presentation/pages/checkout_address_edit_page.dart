import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/unsaved_changes_scope.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_form.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';

/// Editing one saved address from the checkout picker, with
/// the same form and map pin as the profile address book.
/// Saving updates the same saved row through the checkout
/// cubit, which then selects it and follows its governorate
/// shipping fee; leaving without saving changes nothing —
/// the form's governorate and pin only reach checkout on
/// save, never while typing.
///
/// The recipient name and phone start from the profile, not
/// the row: the profile is the source of truth for them, the
/// picker card already shows the account's current values,
/// and the order is placed with them. Saving therefore also
/// refreshes the row's stored name and phone to match.
class CheckoutAddressEditPage extends StatefulWidget {
  const new({
    required this.address,
    required this.rates,
    required this.mapPickerBuilder,
    required this.locationService,
    super.key,
  });

  /// The saved address being edited.
  final DeliveryAddress address;

  /// The active governorate rates, from the checkout state.
  final List<ShippingRate> rates;

  /// The map behind the pin picker; faked in tests.
  final AddressMapPickerBuilder mapPickerBuilder;

  /// Behind the map's my-location button; faked in tests.
  final CurrentLocationService locationService;

  @override
  State<CheckoutAddressEditPage> createState() =>
      _CheckoutAddressEditPageState();
}

class _CheckoutAddressEditPageState extends State<CheckoutAddressEditPage> {
  final GlobalKey<AddressFormState> _formKey = GlobalKey<AddressFormState>();
  bool _saving = false;
  bool _dirty = false;
  bool _saved = false;

  Future<void> _save() async {
    final l10n = context.l10n;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    if (!form.pinDropped) {
      showAppSnackBar(
        context,
        message: l10n.checkoutMapPinRequired,
        kind: AppSnackBarKind.error,
      );
      return;
    }
    setState(() => _saving = true);
    final failure = await context.read<CheckoutCubit>().updateSavedAddress(
      form.buildAddress(id: widget.address.id),
    );
    if (!mounted) return;
    if (failure == null) {
      // Let the unsaved-changes guard stand down, then leave
      // without its dialog.
      setState(() => _saved = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    } else {
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        message: failure.localized(l10n),
        kind: AppSnackBarKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = context.watch<AuthCubit>().state.profile;
    final profileName = profile?.fullName?.trim() ?? '';
    final profilePhone = profile?.phone?.trim() ?? '';
    // The form pre-fills from the address, so the profile's
    // current name and phone ride on the copy it receives;
    // an empty profile value keeps the row's stored one.
    final initial = widget.address.copyWith(
      recipientName: profileName.isEmpty ? null : profileName,
      phone: profilePhone.isEmpty ? null : profilePhone,
    );

    return UnsavedChangesScope(
      isDirty: _dirty && !_saved,
      blockPop: _saving,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.addressesEdit)),
        body: Column(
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
                  AddressForm(
                    key: _formKey,
                    rates: widget.rates,
                    initialAddress: initial,
                    // The default address stays the default; a
                    // non-default one may be promoted here.
                    showDefaultToggle: !widget.address.isDefault,
                    enabled: !_saving,
                    mapPickerBuilder: widget.mapPickerBuilder,
                    locationService: widget.locationService,
                    onDirtyChanged: (dirty) {
                      if (mounted && dirty != _dirty) {
                        setState(() => _dirty = dirty);
                      }
                    },
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.s16,
                AppSpacing.screen,
                AppSpacing.s16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : () => unawaited(_save()),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.saveChanges),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
