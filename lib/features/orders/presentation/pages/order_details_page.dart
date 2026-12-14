import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/core/errors/failure_message.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_state.dart';
import 'package:matjary/features/orders/presentation/widgets/order_labels.dart';
import 'package:matjary/features/orders/presentation/widgets/order_timeline.dart';
import 'package:matjary/features/orders/presentation/widgets/order_tracking_map.dart';

/// One order in full, with live tracking: status timeline,
/// the courier on the map (Realtime), item and address
/// snapshots, the money breakdown and payment state.
///
/// The demo courier simulation lives here too, clearly
/// labelled: one tap plays the store and courier until
/// delivery, stepping through the backend RPC so the map,
/// timeline and list all move from real data. Cancelling is
/// offered only while the backend allows it (pending).
class OrderDetailsPage extends StatefulWidget {
  const new({this.mapBuilder = buildOsmOrderTrackingMap, super.key});

  /// The tracking map. Injectable so tests stand a fake in
  /// for the real tiles.
  final OrderTrackingMapBuilder mapBuilder;

  @override
  State<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<OrderDetailsCubit>().load());
    });
  }

  Future<void> _confirmCancel(OrderDetails details) async {
    final l10n = context.l10n;
    final cubit = context.read<OrderDetailsCubit>();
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
                l10n.orderCancelConfirmTitle,
                style: Theme.of(dialogContext).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.orderCancelConfirmBody,
                style: Theme.of(dialogContext).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.orderCancelButton),
              ),
              const SizedBox(height: AppSpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.orderKeepButton),
              ),
            ],
          ),
        ),
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    final failure = await cubit.cancelOrder();
    if (!mounted) return;
    showAppSnackBar(
      context,
      message: failure?.localized(l10n) ?? l10n.orderCancelledSuccess,
      kind: failure == null ? AppSnackBarKind.success : AppSnackBarKind.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderDetailsTitle),
        // Arriving from the checkout success screen replaces
        // the stack, so back falls back to the orders list
        // instead of leaving the app.
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                tooltip: l10n.back,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go(AppRoutes.orders),
              ),
      ),
      body: BlocConsumer<OrderDetailsCubit, OrderDetailsState>(
        listenWhen: (previous, current) =>
            previous.simulationFailure != current.simulationFailure &&
            current.simulationFailure != null,
        listener: (context, state) {
          showAppSnackBar(
            context,
            message: state.simulationFailure!.localized(l10n),
            kind: AppSnackBarKind.error,
          );
        },
        builder: (context, state) {
          return switch (state.status) {
            OrderDetailsStatus.loading => const _DetailsLoading(),
            OrderDetailsStatus.error => _DetailsMessage(
              icon: state.failure is NotFoundFailure
                  ? Icons.receipt_long_outlined
                  : Icons.cloud_off_outlined,
              title: state.failure is NotFoundFailure
                  ? l10n.orderNotFoundTitle
                  : l10n.ordersLoadErrorTitle,
              body: state.failure is NotFoundFailure
                  ? l10n.orderNotFoundBody
                  : state.failure?.localized(l10n) ?? l10n.failureUnexpected,
              actionLabel: state.failure is NotFoundFailure
                  ? l10n.ordersTitle
                  : l10n.retry,
              onAction: state.failure is NotFoundFailure
                  ? () => context.go(AppRoutes.orders)
                  : () => unawaited(context.read<OrderDetailsCubit>().load()),
            ),
            OrderDetailsStatus.ready => _DetailsBody(
              state: state,
              mapBuilder: widget.mapBuilder,
              onCancel: () => unawaited(_confirmCancel(state.details!)),
            ),
          };
        },
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const new({
    required this.state,
    required this.mapBuilder,
    required this.onCancel,
  });

  final OrderDetailsState state;
  final OrderTrackingMapBuilder mapBuilder;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final details = state.details!;
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final tracking = details.tracking;
    final hasMap =
        details.address.hasPin ||
        (tracking != null && tracking.hasCourierPosition);

    return RefreshIndicator(
      onRefresh: () => context.read<OrderDetailsCubit>().refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.s16,
          AppSpacing.screen,
          AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.checkoutOrderNumber(details.shortId),
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.s4),
                        Text(
                          l10n.orderPlacedOn(
                            formatOrderDate(details.placedAt, l10n),
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                          // No maxLines/ellipsis: the full date
                          // wraps onto a second line instead of
                          // being cut next to the status chip.
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: OrderStatusChip(status: details.status),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (details.status == OrderStatus.cancelled) ...[
            const SizedBox(height: AppSpacing.s12),
            _Banner(
              icon: Icons.cancel_outlined,
              message: l10n.orderCancelledBanner,
              color: colors.error,
            ),
          ],
          if (details.status == OrderStatus.delivered) ...[
            const SizedBox(height: AppSpacing.s12),
            _Banner(
              icon: Icons.check_circle_outline,
              message: l10n.orderDeliveredBanner,
              color: colors.textAccent,
            ),
          ],
          if (details.status != OrderStatus.cancelled) ...[
            const SizedBox(height: AppSpacing.s12),
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.orderTimelineTitle,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    OrderTimeline(status: details.status),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          Text(
            l10n.orderTrackingTitle,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.s12),
          if (hasMap)
            mapBuilder(context, details: details)
          else
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.delivery_dining_outlined,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        details.address.hasPin
                            ? l10n.orderTrackingWaiting
                            : l10n.orderTrackingNoPin,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (details.canSimulateDelivery || state.simulating) ...[
            const SizedBox(height: AppSpacing.s12),
            _SimulationCard(state: state),
          ],
          const SizedBox(height: AppSpacing.s24),
          _ItemsCard(details: details),
          const SizedBox(height: AppSpacing.s12),
          _SummaryCard(details: details),
          const SizedBox(height: AppSpacing.s12),
          _AddressCard(details: details),
          if (details.isCancellable) ...[
            const SizedBox(height: AppSpacing.s24),
            OutlinedButton.icon(
              onPressed: state.cancelling ? null : onCancel,
              icon: state.cancelling
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cancel_outlined),
              label: Text(l10n.orderCancelButton),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The clearly-labelled demo courier control. Starting it
/// steps the order through the backend simulation; the map
/// and timeline move from the realtime updates that follow.
class _SimulationCard extends StatelessWidget {
  const new({required this.state});

  final OrderDetailsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final cubit = context.read<OrderDetailsCubit>();

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.science_outlined, color: colors.accentText),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    l10n.orderSimulateButton,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              state.simulating ? l10n.orderSimulating : l10n.orderSimulateBody,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            if (state.simulating)
              OutlinedButton.icon(
                onPressed: cubit.stopSimulation,
                icon: const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                label: Text(l10n.orderSimulateStop),
              )
            else
              FilledButton.icon(
                key: const Key('order-simulation-button'),
                onPressed: cubit.startSimulation,
                icon: const Icon(Icons.play_arrow_outlined),
                label: Text(l10n.orderSimulateButton),
              ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const new({required this.icon, required this.message, required this.color});

  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const new({required this.details});

  final OrderDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderItemsTitle,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            for (final (index, item) in details.items.indexed) ...[
              if (index > 0) const Divider(height: AppSpacing.s24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: CatalogImage(
                        imageUrl: item.imageUrl,
                        memCacheWidth: 160,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.nameFor(isArabic: isArabic),
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.variantLabelFor(isArabic: isArabic)
                            case final variant?)
                          Text(
                            variant,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: AppSpacing.s4),
                        Text(
                          '${item.quantity} × '
                          '${formatEgpPrice(item.unitPrice, l10n)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Text(
                    formatEgpPrice(item.lineTotal, l10n),
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const new({required this.details});

  final OrderDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final paymentStatus = details.paymentStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.checkoutSummaryTitle,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            _SummaryRow(
              label: l10n.cartSubtotal,
              value: formatEgpPrice(details.subtotal, l10n),
            ),
            if (details.discountAmount > 0)
              _SummaryRow(
                label: details.promoCode == null
                    ? l10n.cartDiscount
                    : l10n.orderPromoApplied(details.promoCode!),
                value: '- ${formatEgpPrice(details.discountAmount, l10n)}',
              ),
            _SummaryRow(
              label: l10n.checkoutShipping,
              value: formatEgpPrice(details.shippingFee, l10n),
            ),
            const Divider(height: AppSpacing.s24),
            _SummaryRow(
              label: l10n.cartTotal,
              value: formatEgpPrice(details.total, l10n),
              emphasized: true,
            ),
            const SizedBox(height: AppSpacing.s12),
            _SummaryRow(
              label: l10n.checkoutPaymentTitle,
              stacked: true,
              value: paymentStatus == null
                  ? paymentMethodLabel(details.paymentMethod, l10n)
                  : '${paymentMethodLabel(details.paymentMethod, l10n)}'
                        ' · '
                        '${paymentStatusLabel(paymentStatus, l10n)}',
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.stacked = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  /// Long values (the payment method + status line) sit
  /// under their label at full width, start-aligned, so the
  /// Arabic text reads right-to-left from the card's start
  /// edge instead of wrapping inside a half-width end box.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final style = emphasized
        ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)
        : textTheme.bodyMedium;
    final labelText = Text(
      label,
      style: style?.copyWith(
        color: emphasized ? colors.textPrimary : colors.textSecondary,
      ),
    );
    final valueStyle = style?.copyWith(
      color: emphasized ? colors.textAccent : colors.textPrimary,
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s4),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelText,
                const SizedBox(height: AppSpacing.s4),
                Text(value, textAlign: TextAlign.start, style: valueStyle),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The label keeps its intrinsic width (wrapping
                // only if it must); the value is pinned to the
                // card's far edge. An Expanded label used to
                // split the row 50/50 and left the money values
                // floating mid-card.
                Flexible(child: labelText),
                const SizedBox(width: AppSpacing.s12),
                const Spacer(),
                Text(value, textAlign: TextAlign.end, style: valueStyle),
              ],
            ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const new({required this.details});

  final OrderDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final address = details.address;
    final lines = <String>[
      [
        address.street,
        if (address.building != null)
          '${l10n.checkoutBuilding} ${address.building}',
        if (address.floor != null) '${l10n.checkoutFloor} ${address.floor}',
        if (address.apartment != null)
          '${l10n.checkoutApartment} ${address.apartment}',
      ].join(isArabic ? '، ' : ', '),
      [
        address.city,
        ?address.governorateNameFor(isArabic: isArabic),
      ].join(isArabic ? '، ' : ', '),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.checkoutAddressTitle,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(
              address.recipientName,
              style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              address.phone,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            for (final line in lines) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                line,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            if (address.notes != null) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.orderDeliveryNotes(address.notes!),
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            if (details.notes != null) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(
                l10n.orderDeliveryNotes(details.notes!),
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailsLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget block(double height) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      );
    }

    return Semantics(
      label: context.l10n.orderDetailsLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
          children: [
            block(88),
            const SizedBox(height: AppSpacing.s12),
            block(220),
            const SizedBox(height: AppSpacing.s12),
            block(300),
            const SizedBox(height: AppSpacing.s12),
            block(160),
          ],
        ),
      ),
    );
  }
}

class _DetailsMessage extends StatelessWidget {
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
