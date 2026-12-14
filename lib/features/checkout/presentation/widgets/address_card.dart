import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// One saved address as a card: its label (or recipient), the
/// default badge, and the delivery lines. Shared by the
/// checkout picker (where [selected] draws the primary border
/// and check, like the payment methods) and the profile
/// address book (where [actions] carries edit/delete/default).
class AddressCard extends StatelessWidget {
  const new({
    required this.address,
    required this.governorateName,
    this.selected = false,
    this.onTap,
    this.actions,
    this.recipientName,
    this.phone,
    super.key,
  });

  final DeliveryAddress address;

  /// The governorate's localized name, resolved by the caller
  /// from the shipping rates (the address only stores its code).
  final String governorateName;

  final bool selected;
  final VoidCallback? onTap;

  /// Trailing actions (address book only).
  final Widget? actions;

  /// Overrides for the recipient line: checkout shows the
  /// account's current name/phone, because the profile is the
  /// source of truth for them.
  final String? recipientName;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final title = (address.label?.trim().isNotEmpty ?? false)
        ? address.label!.trim()
        : (recipientName ?? address.recipientName);
    final detailParts = <String>[
      address.street,
      if (address.building?.trim().isNotEmpty ?? false)
        '${l10n.checkoutBuilding} ${address.building!.trim()}',
      if (address.floor?.trim().isNotEmpty ?? false)
        '${l10n.checkoutFloor} ${address.floor!.trim()}',
      if (address.apartment?.trim().isNotEmpty ?? false)
        '${l10n.checkoutApartment} ${address.apartment!.trim()}',
      address.city,
      governorateName,
    ];

    final content = Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: selected
              ? colors.primary
              : colors.outline.withValues(alpha: 0.24),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.location_on_outlined,
            color: selected ? colors.textAccent : colors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (address.isDefault)
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacing.s8,
                          vertical: AppSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          l10n.addressesDefault,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.textAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  '${recipientName ?? address.recipientName} · '
                  '${phone ?? address.phone}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  detailParts.join('، '),
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (address.notes?.trim().isNotEmpty ?? false) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    address.notes!.trim(),
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions != null) ...[
            const SizedBox(width: AppSpacing.s8),
            actions!,
          ] else if (onTap != null) ...[
            const SizedBox(width: AppSpacing.s12),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? colors.textAccent : colors.textSecondary,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: content,
        ),
      ),
    );
  }
}
