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
import 'package:matjary/core/widgets/ambient_stage.dart';
import 'package:matjary/core/widgets/back_to_home_scope.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_state.dart';
import 'package:matjary/features/orders/presentation/widgets/order_labels.dart';

/// "My orders": the customer's order history, newest first,
/// each with its live status. Outside the shell like product
/// details and checkout, pushed from the profile or the
/// checkout success screen; guests never reach it (the
/// router sends them to sign-in with a return location).
///
/// The list updates itself: a Realtime tick re-reads it, so
/// a status change lands without pull-to-refresh (which is
/// there too).
class OrdersPage extends StatefulWidget {
  const new({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<OrdersCubit>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // With nothing under it in the stack (a guard return or
    // a `go`), Android back goes home instead of leaving
    // the app; pushed from the profile it pops back there.
    // The app-bar button follows the same rule.
    return BackToHomeScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.ordersTitle),
          leading: Navigator.of(context).canPop()
              ? null
              : IconButton(
                  tooltip: l10n.back,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.go(AppRoutes.home),
                ),
        ),
        body: BlocBuilder<OrdersCubit, OrdersState>(
          builder: (context, state) {
            return switch (state.status) {
              OrdersStatus.loading => const _OrdersLoading(),
              OrdersStatus.error => _OrdersMessage(
                icon: Icons.cloud_off_outlined,
                title: l10n.ordersLoadErrorTitle,
                body: state.failure?.localized(l10n) ?? l10n.failureUnexpected,
                actionLabel: l10n.retry,
                onAction: () => unawaited(context.read<OrdersCubit>().load()),
              ),
              OrdersStatus.ready when state.orders.isEmpty => _OrdersMessage(
                icon: Icons.receipt_long_outlined,
                title: l10n.ordersEmptyTitle,
                body: l10n.ordersEmptyBody,
                actionLabel: l10n.cartBrowseProducts,
                onAction: () => context.go(AppRoutes.catalog),
              ),
              OrdersStatus.ready => RefreshIndicator(
                onRefresh: () => context.read<OrdersCubit>().refresh(),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.screen,
                    AppSpacing.s16,
                    AppSpacing.screen,
                    AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: state.orders.length,
                  itemBuilder: (context, index) {
                    final order = state.orders[index];
                    return EntranceAnimation(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          bottom: AppSpacing.s12,
                        ),
                        child: _OrderCard(order: order),
                      ),
                    );
                  },
                ),
              ),
            };
          },
        ),
      ),
    );
  }
}

/// One order: number, date, status, thumbnails, item count,
/// payment and total. The whole card opens the details and
/// live tracking.
class _OrderCard extends StatelessWidget {
  const new({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final paymentStatus = order.paymentStatus;

    return MergeSemantics(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.orderLocation(order.id)),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.checkoutOrderNumber(order.shortId),
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            l10n.orderPlacedOn(
                              formatOrderDate(order.placedAt, l10n),
                            ),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Flexible(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: OrderStatusChip(status: order.status),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    _Thumbnails(urls: order.thumbnailUrls),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.cartItemsCount(order.itemCount),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            paymentStatus == null
                                ? paymentMethodLabel(order.paymentMethod, l10n)
                                : '${paymentMethodLabel(order.paymentMethod, l10n)}'
                                      ' · '
                                      '${paymentStatusLabel(paymentStatus, l10n)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Flexible(
                      child: Text(
                        formatEgpPrice(order.total, l10n),
                        textAlign: TextAlign.end,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textAccent,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Up to three overlapping item thumbnails, or a quiet
/// placeholder when the snapshots carry no image.
class _Thumbnails extends StatelessWidget {
  const new({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (urls.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Icon(Icons.shopping_bag_outlined, color: colors.textSecondary),
      );
    }
    return SizedBox(
      width: 56 + (urls.length - 1) * 28,
      height: 56,
      child: Stack(
        children: [
          for (final (index, url) in urls.indexed)
            PositionedDirectional(
              start: index * 28.0,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                  border: Border.all(color: colors.surface, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                  child: CatalogImage(imageUrl: url, memCacheWidth: 160),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Skeleton cards in the shape of the list, so the layout
/// does not jump when the orders arrive.
class _OrdersLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: context.l10n.ordersLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
          children: [
            for (var i = 0; i < 3; i++) ...[
              Container(
                height: 132,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
          ],
        ),
      ),
    );
  }
}

/// One centered message for the empty and error states, in
/// the same quiet language as the cart's, over the ambient
/// stage.
class _OrdersMessage extends StatelessWidget {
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
    return AmbientStage(
      child: Center(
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
      ),
    );
  }
}
