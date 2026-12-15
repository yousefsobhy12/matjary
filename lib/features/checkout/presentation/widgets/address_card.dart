import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// One saved address as a card: its label (or recipient), the
/// default badge, and the delivery lines. Shared by the
/// checkout picker (where [selected] draws the primary border
/// and check, like the payment methods, and [onEdit] adds an
/// edit button under the check) and the profile address book
/// (where [actions] carries edit/delete/default).
class AddressCard extends StatelessWidget {
  const new({
    required this.address,
    required this.governorateName,
    this.selected = false,
    this.onTap,
    this.onEdit,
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

  /// Opens the address editor (checkout picker only). Its tap
  /// is separate from [onTap], so editing never just selects.
  final VoidCallback? onEdit;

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
            // One trailing column: the select mark on top and,
            // under it, the space the edit button overlays
            // outside the card's semantics node (below). The
            // column is as wide as the edit target, so the
            // mark stays centered over the pencil in both
            // directions.
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: selected
                      ? colors.textAccent
                      : colors.textSecondary,
                ),
                if (onEdit != null) ...[
                  const SizedBox(height: AppSpacing.s4),
                  const SizedBox(width: 48, height: 48),
                ],
              ],
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    // The edit button sits outside the card's semantics node,
    // like the wishlist heart on product cards: inside
    // ExcludeSemantics it would be unreachable for screen
    // readers, and merged into the card node it could not be
    // activated separately. It overlays the 48dp space the
    // content reserves under the check icon (card padding 16
    // from the end edge; 16 + the 24dp mark + 4 gap from the
    // top), so its tap never falls through to selecting the
    // card.
    return Stack(
      children: [
        Semantics(
          container: true,
          button: true,
          selected: selected,
          onTap: onTap,
          label: title,
          child: ExcludeSemantics(
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: content,
              ),
            ),
          ),
        ),
        if (onEdit != null)
          PositionedDirectional(
            // Under the select mark: card padding, the 24dp
            // mark, and the 4dp gap the content reserves. The
            // extra 1 is the card border the content sits
            // inside, so the pencil centers on the mark.
            top: AppSpacing.s16 + 24 + AppSpacing.s4 + 1,
            end: AppSpacing.s16 + 1,
            child: IconButton(
              tooltip: l10n.addressesEdit,
              onPressed: onEdit,
              // A full 48dp target, like the map buttons.
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    );
  }
}
