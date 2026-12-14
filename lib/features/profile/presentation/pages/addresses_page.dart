import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/checkout/data/services/geolocator_current_location_service.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_card.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_cubit.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_state.dart';
import 'package:matjary/features/profile/presentation/pages/address_edit_page.dart';

/// "My addresses": every saved delivery address, default
/// first, with add/edit/delete and set-default. Checkout
/// pre-selects the default from this same list. Guests never
/// reach it (the router sends them to sign-in with a return
/// location).
class AddressesPage extends StatefulWidget {
  const new({
    this.mapPickerBuilder = buildOsmAddressMapPicker,
    this.locationService = const GeolocatorCurrentLocationService(),
    super.key,
  });

  /// The map behind the add/edit pin picker; faked in tests.
  final AddressMapPickerBuilder mapPickerBuilder;

  /// Behind the map's my-location button; faked in tests.
  final CurrentLocationService locationService;

  @override
  State<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends State<AddressesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<AddressesCubit>().load());
    });
  }

  void _openEditor([DeliveryAddress? address]) {
    final cubit = context.read<AddressesCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BlocProvider.value(
          value: cubit,
          child: AddressEditPage(
            address: address,
            mapPickerBuilder: widget.mapPickerBuilder,
            locationService: widget.locationService,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(DeliveryAddress address) async {
    final l10n = context.l10n;
    final cubit = context.read<AddressesCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: modalGlassBarrierColor,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          tintAlpha: modalGlassTintAlpha,
          padding: const EdgeInsetsDirectional.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.addressesDeleteConfirmTitle,
                style: Theme.of(dialogContext).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.addressesDeleteConfirmBody,
                style: Theme.of(dialogContext).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.delete),
              ),
              const SizedBox(height: AppSpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if ((confirmed ?? false) && address.id != null) {
      await cubit.deleteAddress(address.id!);
    }
  }

  String _governorateName(AddressesState state, DeliveryAddress address) {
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileAddresses)),
      body: BlocConsumer<AddressesCubit, AddressesState>(
        listenWhen: (previous, current) =>
            (previous.notice != current.notice && current.notice != null) ||
            (previous.failure != current.failure &&
                current.failure != null &&
                current.status == AddressesStatus.ready),
        listener: (context, state) {
          final notice = state.notice;
          if (notice != null) {
            showAppSnackBar(
              context,
              message: switch (notice) {
                AddressesNotice.saved => l10n.addressesSaved,
                AddressesNotice.deleted => l10n.addressesDeleted,
                AddressesNotice.defaultUpdated => l10n.addressesDefaultUpdated,
              },
              kind: AppSnackBarKind.success,
            );
          } else if (state.failure != null) {
            showAppSnackBar(
              context,
              message: state.failure!.localized(l10n),
              kind: AppSnackBarKind.error,
            );
          }
        },
        builder: (context, state) {
          return switch (state.status) {
            AddressesStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            AddressesStatus.error => _AddressesMessage(
              icon: Icons.cloud_off_outlined,
              title: l10n.addressesLoadErrorTitle,
              body: state.failure?.localized(l10n) ?? l10n.failureUnexpected,
              actionLabel: l10n.retry,
              onAction: () => unawaited(context.read<AddressesCubit>().load()),
            ),
            AddressesStatus.ready when state.addresses.isEmpty =>
              _AddressesMessage(
                icon: Icons.location_on_outlined,
                title: l10n.addressesEmptyTitle,
                body: l10n.addressesEmptyBody,
                actionLabel: l10n.addressesAdd,
                onAction: _openEditor,
              ),
            AddressesStatus.ready => Column(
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
                      for (final address in state.addresses) ...[
                        AddressCard(
                          address: address,
                          governorateName: _governorateName(state, address),
                          actions: _AddressActions(
                            address: address,
                            busy: state.busyAddressId == address.id,
                            onEdit: () => _openEditor(address),
                            onDelete: () => unawaited(_confirmDelete(address)),
                            onSetDefault: address.id == null
                                ? null
                                : () => unawaited(
                                    context
                                        .read<AddressesCubit>()
                                        .setDefaultAddress(address.id!),
                                  ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                      ],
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
                    child: FilledButton.icon(
                      onPressed: _openEditor,
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: Text(l10n.addressesAdd),
                    ),
                  ),
                ),
              ],
            ),
          };
        },
      ),
    );
  }
}

/// Edit/delete/set-default for one address card. Icon buttons
/// with tooltips so the card survives large text scales; the
/// set-default star only shows on non-default addresses.
class _AddressActions extends StatelessWidget {
  const new({
    required this.address,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final DeliveryAddress address;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onSetDefault;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (busy) {
      return const Padding(
        padding: EdgeInsetsDirectional.all(AppSpacing.s12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.edit,
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
        if (!address.isDefault)
          IconButton(
            tooltip: l10n.addressesSetDefault,
            onPressed: onSetDefault,
            icon: const Icon(Icons.star_outline),
          ),
        IconButton(
          tooltip: l10n.delete,
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    );
  }
}

/// One centered message for the empty and error states, in the
/// same quiet language as checkout's.
class _AddressesMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
            const SizedBox(height: AppSpacing.s20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
