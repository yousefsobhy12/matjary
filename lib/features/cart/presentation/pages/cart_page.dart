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
import 'package:matjary/core/widgets/app_nav_bar.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/entrance_animation.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The cart tab: the account's lines with quantities, a promo
/// code field, and the totals — subtotal, the validated discount
/// and the payable total.
///
/// The header is deliberately plain — a title and a count pill
/// on the page background, like the wishlist — because this
/// screen is a quiet list, not a hero. Guests never reach this
/// tab — the router sends them to sign-in with a return
/// location — so there is no guest state here, only loading,
/// empty, error, and the list itself.
///
/// The summary's checkout button pushes the checkout screen
/// (address, map pin, shipping and order confirmation).
class CartPage extends StatefulWidget {
  const new({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<CartCubit>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Column(
        children: [
          const _CartHeader(),
          Expanded(
            child: BlocBuilder<CartCubit, CartState>(
              builder: (context, state) {
                return switch (state.status) {
                  CartStatus.loading => const _CartLoading(),
                  CartStatus.error => _CartMessage(
                    icon: Icons.cloud_off_outlined,
                    title: l10n.cartLoadErrorTitle,
                    body:
                        state.failure?.localized(l10n) ??
                        l10n.failureUnexpected,
                    actionLabel: l10n.retry,
                    onAction: () => unawaited(context.read<CartCubit>().load()),
                  ),
                  CartStatus.empty => _CartMessage(
                    icon: Icons.shopping_bag_outlined,
                    title: l10n.cartEmptyTitle,
                    body: l10n.cartEmptyBody,
                    actionLabel: l10n.cartBrowseProducts,
                    onAction: () => context.go(AppRoutes.catalog),
                  ),
                  CartStatus.loaded => _CartContent(state: state),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The plain header: the title and a count pill on the page
/// background. No stage, no icon — this screen is a quiet list,
/// not a hero.
class _CartHeader extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.s12,
          AppSpacing.screen,
          AppSpacing.s16,
        ),
        child: EntranceAnimation(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cartTitle,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              BlocSelector<CartCubit, CartState, int>(
                selector: (state) => state.totalQuantity,
                builder: (context, count) {
                  if (count == 0) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      l10n.cartItemsCount(count),
                      softWrap: false,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The loaded cart: the lines above a summary with the promo
/// field and the totals. The summary stays pinned at the bottom
/// of the tab (above the floating nav bar) while the lines scroll.
class _CartContent extends StatelessWidget {
  const new({required this.state});

  final CartState state;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = AppNavBar.clearance(context);
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<CartCubit>().refresh(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.screen,
                AppSpacing.s4,
                AppSpacing.screen,
                AppSpacing.s16,
              ),
              itemCount: state.lines.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.s12),
              itemBuilder: (context, index) {
                final line = state.lines[index];
                return EntranceAnimation(
                  key: ValueKey(line.id),
                  index: index % 10,
                  child: _CartLineRow(line: line),
                );
              },
            ),
          ),
        ),
        _CartSummary(state: state, bottomPadding: bottomPadding),
      ],
    );
  }
}

/// One cart line: the product photo, name and variant, the unit
/// price, a quantity stepper and the line total, with a remove
/// button.
///
/// The stepper's minus at quantity 1 removes the line — the
/// standard store behaviour — instead of leaving a disabled
/// button the user cannot explain. The plus stops at the stock
/// on screen; a stale stock is reported, not silently ignored.
class _CartLineRow extends StatelessWidget {
  const new({required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = line.product.nameFor(isArabic: isArabic);
    final variantLabel = line.variantLabelFor(isArabic: isArabic);
    final discount = line.discountPercent;

    // Captured before any await: a successful removal unmounts
    // this row, so afterwards there is no mounted context left
    // to show the confirmation (or an undo) from.
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<CartCubit>();

    void showFailure(Failure? failure) {
      if (failure == null) return;
      showAppSnackBarOn(
        messenger,
        message: failure.localized(l10n),
        kind: AppSnackBarKind.error,
      );
    }

    Future<void> removeLine() async {
      final removed = line;
      final failure = await cubit.remove(removed.id);
      if (failure != null) {
        showFailure(failure);
        return;
      }
      showAppSnackBarOn(
        messenger,
        message: l10n.cartRemoved,
        kind: AppSnackBarKind.success,
        actionLabel: l10n.cartUndo,
        onAction: () => unawaited(
          cubit
              .add(
                removed.productId,
                variantId: removed.variantId,
                quantity: removed.quantity,
              )
              .then(showFailure),
        ),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outline.withValues(alpha: 0.14)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card - 4),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: CatalogImage(
                    imageUrl: line.product.imageUrl,
                    memCacheWidth: 240,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (variantLabel != null) ...[
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        variantLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s4),
                    Wrap(
                      spacing: AppSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatEgpPrice(line.unitPrice, l10n),
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (line.compareAtPrice != null)
                          Text(
                            formatEgpPrice(line.compareAtPrice!, l10n),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        if (discount != null)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              l10n.discountBadge(discount),
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              BlocSelector<CartCubit, CartState, bool>(
                selector: (state) => state.isUpdating(line.id),
                builder: (context, busy) {
                  return IconButton(
                    tooltip: l10n.cartRemove,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: busy ? null : removeLine,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              _QuantityStepper(
                line: line,
                onFailure: showFailure,
                onRemove: removeLine,
              ),
              const Spacer(),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    formatEgpPrice(line.lineTotal, l10n),
                    softWrap: false,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Minus / quantity / plus. Minus at 1 removes the line; plus
/// stops at the stock on screen. While a write is in flight the
/// stepper stays inert.
class _QuantityStepper extends StatelessWidget {
  const new({
    required this.line,
    required this.onFailure,
    required this.onRemove,
  });

  final CartLine line;
  final void Function(Failure?) onFailure;

  /// Minus at quantity 1: removes the line through the row's
  /// handler, so the removed snackbar with its undo shows the
  /// same way as the trash button.
  final Future<void> Function() onRemove;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<CartCubit, CartState, bool>(
      selector: (state) => state.isUpdating(line.id),
      builder: (context, busy) {
        final atMax = line.quantity >= line.maxStock;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepperButton(
              icon: Icons.remove,
              tooltip: context.l10n.cartQuantityDecrease,
              enabled: !busy,
              onPressed: () async {
                if (line.quantity <= 1) {
                  await onRemove();
                  return;
                }
                final failure = await context.read<CartCubit>().updateQuantity(
                  line.id,
                  line.quantity - 1,
                );
                onFailure(failure);
              },
            ),
            Container(
              constraints: const BoxConstraints(minWidth: 40),
              alignment: Alignment.center,
              child: Text(
                '${line.quantity}',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            _StepperButton(
              icon: Icons.add,
              tooltip: context.l10n.cartQuantityIncrease,
              enabled: !busy && !atMax,
              onPressed: () async {
                final failure = await context.read<CartCubit>().updateQuantity(
                  line.id,
                  line.quantity + 1,
                );
                onFailure(failure);
              },
            ),
          ],
        );
      },
    );
  }
}

class _StepperButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 48dp touch target around the same 36dp visual circle:
    // the outlined button would grow its circle to the target,
    // so the ring is drawn inside a full-size ink response.
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      onTap: enabled ? onPressed : null,
      child: ExcludeSemantics(
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.outline.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: enabled
                          ? colors.textAccent
                          : colors.textSecondary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The summary pinned under the lines: the promo field (or the
/// applied code with its discount), then subtotal, discount and
/// the payable total.
class _CartSummary extends StatefulWidget {
  const new({required this.state, required this.bottomPadding});

  final CartState state;
  final double bottomPadding;

  @override
  State<_CartSummary> createState() => _CartSummaryState();
}

class _CartSummaryState extends State<_CartSummary> {
  final TextEditingController _promoController = TextEditingController();

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final state = widget.state;
    final totals = state.totals;
    final promo = state.promo;

    Widget totalRow(
      String label,
      String value, {
      bool bold = false,
      Color? valueColor,
    }) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.s8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: (bold ? textTheme.titleMedium : textTheme.bodyLarge)
                    ?.copyWith(
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
                    ),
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
                  style: (bold ? textTheme.titleLarge : textTheme.bodyLarge)
                      ?.copyWith(
                        fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                        color: valueColor,
                      ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.screen,
        AppSpacing.s16,
        AppSpacing.screen,
        widget.bottomPadding,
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
          if (promo != null)
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: colors.textAccent,
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Flexible(
                          child: Text(
                            promo.code,
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.textAccent,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                TextButton.icon(
                  onPressed: () => context.read<CartCubit>().removePromo(),
                  icon: const Icon(Icons.close, size: 18),
                  label: Text(l10n.cartPromoRemove),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.cartPromoLabel,
                      hintText: l10n.cartPromoHint,
                      errorText: state.promoError
                          ? l10n.cartPromoInvalid
                          : null,
                    ),
                    onSubmitted: (_) => _applyPromo(),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                FilledButton(
                  onPressed: state.promoApplying ? null : _applyPromo,
                  child: state.promoApplying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.cartPromoApply),
                ),
              ],
            ),
          totalRow(l10n.cartSubtotal, formatEgpPrice(totals.subtotal, l10n)),
          if (promo != null)
            totalRow(
              '${l10n.cartDiscount} (${promo.code})',
              '- ${formatEgpPrice(totals.discountAmount, l10n)}',
              valueColor: colors.textAccent,
            ),
          totalRow(
            l10n.cartTotal,
            formatEgpPrice(totals.total, l10n),
            bold: true,
          ),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              // Inert while a quantity write or promo check is
              // in flight, so checkout never opens on totals
              // that are about to change under it.
              onPressed: state.updatingIds.isNotEmpty || state.promoApplying
                  ? null
                  : () => context.push(AppRoutes.checkout),
              child: Text(l10n.cartCheckout),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyPromo() async {
    final code = _promoController.text;
    if (code.trim().isEmpty) return;
    await context.read<CartCubit>().applyPromo(code);
    if (!mounted) return;
    if (context.read<CartCubit>().state.promo != null) {
      _promoController.clear();
    }
  }
}

/// Skeleton in the shape of the cart — line cards and a summary
/// — so the layout does not jump when the lines arrive.
class _CartLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget block({required double height, double? width}) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      );
    }

    return Semantics(
      label: context.l10n.cartLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s4,
            AppSpacing.screen,
            AppSpacing.s16,
          ),
          itemCount: 3,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.s12),
          itemBuilder: (context, index) {
            return Container(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  block(height: 76, width: 76),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        block(height: 16),
                        const SizedBox(height: AppSpacing.s8),
                        block(height: 14, width: 120),
                        const SizedBox(height: AppSpacing.s8),
                        block(height: 14, width: 80),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One centered message for the empty and error states: a plain
/// muted circle icon, a title, a body, and the action that fixes it.
class _CartMessage extends StatelessWidget {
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
