import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/unsaved_changes_scope.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/checkout/data/services/geolocator_current_location_service.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_form.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_state.dart';

/// Add or edit one saved address, with the same form and map
/// pin as checkout. A new address pre-fills the recipient name
/// and phone from the profile. Saving goes through the shared
/// [AddressesCubit], so the list behind is already refreshed
/// when this page closes.
class AddressEditPage extends StatefulWidget {
  const new({
    this.address,
    this.mapPickerBuilder = buildOsmAddressMapPicker,
    this.locationService = const GeolocatorCurrentLocationService(),
    super.key,
  });

  /// The address being edited, or null to add a new one.
  final DeliveryAddress? address;

  /// The map behind the pin picker; faked in tests.
  final AddressMapPickerBuilder mapPickerBuilder;

  /// Behind the map's my-location button; faked in tests.
  final CurrentLocationService locationService;

  @override
  State<AddressEditPage> createState() => _AddressEditPageState();
}

class _AddressEditPageState extends State<AddressEditPage> {
  final GlobalKey<AddressFormState> _formKey = GlobalKey<AddressFormState>();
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
    final saved = await context.read<AddressesCubit>().saveAddress(
      form.buildAddress(id: widget.address?.id),
    );
    if (!mounted) return;
    if (saved) {
      // Let the unsaved-changes guard stand down, then leave
      // without its dialog.
      setState(() => _saved = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    } else {
      final failure = context.read<AddressesCubit>().state.failure;
      if (failure != null) {
        showAppSnackBar(
          context,
          message: failure.localized(l10n),
          kind: AppSnackBarKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = context.watch<AuthCubit>().state.profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.address == null ? l10n.addressesAdd : l10n.addressesEdit,
        ),
      ),
      body: BlocBuilder<AddressesCubit, AddressesState>(
        builder: (context, state) {
          return UnsavedChangesScope(
            isDirty: _dirty && !_saved,
            blockPop: state.saving,
            child: Column(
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
                        rates: state.rates,
                        initialAddress: widget.address,
                        initialName: profile?.fullName?.trim() ?? '',
                        initialPhone: profile?.phone?.trim() ?? '',
                        initialGovernorateCode: state.rates.isEmpty
                            ? null
                            : state.rates.first.governorateCode,
                        showDefaultToggle:
                            !(widget.address?.isDefault ?? false),
                        enabled: !state.saving,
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
                      onPressed: state.saving ? null : () => unawaited(_save()),
                      child: state.saving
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
          );
        },
      ),
    );
  }
}
