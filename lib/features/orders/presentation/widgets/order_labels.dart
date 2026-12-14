import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

/// Localized words for order enums, in one place so the list,
/// the details and the timeline never disagree.

String orderStatusLabel(OrderStatus status, AppLocalizations l10n) {
  return switch (status) {
    OrderStatus.pending => l10n.orderStatusPending,
    OrderStatus.confirmed => l10n.orderStatusConfirmed,
    OrderStatus.preparing => l10n.orderStatusPreparing,
    OrderStatus.shipped => l10n.orderStatusShipped,
    OrderStatus.delivered => l10n.orderStatusDelivered,
    OrderStatus.cancelled => l10n.orderStatusCancelled,
  };
}

IconData orderStatusIcon(OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => Icons.schedule_outlined,
    OrderStatus.confirmed => Icons.receipt_long_outlined,
    OrderStatus.preparing => Icons.inventory_2_outlined,
    OrderStatus.shipped => Icons.delivery_dining_outlined,
    OrderStatus.delivered => Icons.check_circle_outline,
    OrderStatus.cancelled => Icons.cancel_outlined,
  };
}

String paymentMethodLabel(CheckoutPaymentMethod method, AppLocalizations l10n) {
  return switch (method) {
    CheckoutPaymentMethod.cashOnDelivery => l10n.checkoutCashOnDelivery,
    CheckoutPaymentMethod.card => l10n.orderPaymentCard,
    CheckoutPaymentMethod.wallet => l10n.orderPaymentWallet,
  };
}

String paymentStatusLabel(OrderPaymentStatus status, AppLocalizations l10n) {
  return switch (status) {
    OrderPaymentStatus.pending => l10n.orderPaymentStatusPending,
    OrderPaymentStatus.paid => l10n.orderPaymentStatusPaid,
    OrderPaymentStatus.failed => l10n.orderPaymentStatusFailed,
    OrderPaymentStatus.cancelled => l10n.orderPaymentStatusCancelled,
    OrderPaymentStatus.refunded => l10n.orderPaymentStatusRefunded,
  };
}

/// A placed-at date and time in the app's language, with
/// Western digits in both (the price convention Egyptian
/// stores use, kept for dates too so numbers never flip
/// shape between languages).
String formatOrderDate(DateTime date, AppLocalizations l10n) {
  final locale = l10n.localeName == 'ar' ? 'ar_EG' : 'en_US';
  final formatted = DateFormat.yMMMd(locale).add_jm().format(date);
  return formatted.replaceAllMapped(
    RegExp('[٠-٩]'),
    (match) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(match.group(0)!)}',
  );
}

/// A time of day for the delivery estimate, same digit rule
/// as [formatOrderDate].
String formatOrderTime(DateTime date, AppLocalizations l10n) {
  final locale = l10n.localeName == 'ar' ? 'ar_EG' : 'en_US';
  final formatted = DateFormat.jm(locale).format(date);
  return formatted.replaceAllMapped(
    RegExp('[٠-٩]'),
    (match) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(match.group(0)!)}',
  );
}

/// The status pill on order cards and the details header:
/// icon plus label, tinted by where the order stands. Text
/// always sits on a token color pair that passes contrast in
/// both themes.
class OrderStatusChip extends StatelessWidget {
  const new({required this.status, super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final (background, foreground) = switch (status) {
      OrderStatus.pending => (
        colors.accent.withValues(alpha: 0.18),
        colors.accentText,
      ),
      OrderStatus.confirmed || OrderStatus.preparing => (
        colors.primary.withValues(alpha: 0.14),
        colors.textAccent,
      ),
      OrderStatus.shipped => (
        colors.primary.withValues(alpha: 0.22),
        colors.textAccent,
      ),
      OrderStatus.delivered => (
        colors.primary.withValues(alpha: 0.14),
        colors.textAccent,
      ),
      OrderStatus.cancelled => (
        colors.error.withValues(alpha: 0.14),
        colors.error,
      ),
    };
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(orderStatusIcon(status), size: 16, color: foreground),
          const SizedBox(width: AppSpacing.s6),
          Flexible(
            child: Text(
              orderStatusLabel(status, l10n),
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
