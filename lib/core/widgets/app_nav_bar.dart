import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

/// The floating glass bottom bar, like Evolo's: the page scrolls behind
/// it and the blur shows through. Glass belongs on floating surfaces
/// only, and this is the main one.
class AppNavBar extends StatelessWidget {
  const new({super.key, required this.currentTab, required this.onTabSelected});

  final AppNavTab currentTab;
  final ValueChanged<AppNavTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tabs = <(AppNavTab, IconData, IconData, String)>[
      (AppNavTab.home, Icons.home_outlined, Icons.home, l10n.navHome),
      (
        AppNavTab.catalog,
        Icons.grid_view_outlined,
        Icons.grid_view,
        l10n.navCatalog,
      ),
      (
        AppNavTab.wishlist,
        Icons.favorite_border,
        Icons.favorite,
        l10n.navWishlist,
      ),
      (
        AppNavTab.cart,
        Icons.shopping_bag_outlined,
        Icons.shopping_bag,
        l10n.navCart,
      ),
      (AppNavTab.profile, Icons.person_outline, Icons.person, l10n.navProfile),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          AppSpacing.s12,
        ),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Row(
            children: [
              for (final (tab, icon, selectedIcon, label) in tabs)
                Expanded(
                  child: _NavItem(
                    icon: tab == currentTab ? selectedIcon : icon,
                    label: label,
                    selected: tab == currentTab,
                    onTap: () => onTabSelected(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.textAccent : colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: AppSpacing.s8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
