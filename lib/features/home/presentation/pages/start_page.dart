import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

/// Temporary S2 design showcase: tokens, typography, buttons, a product
/// card placeholder and a floating glass surface, in Light and Dark.
///
/// Replaced by the real home screen in S6. The only controls are the
/// theme toggle and small selection demos, so nothing here is a dead
/// button pretending to be a feature.
class StartPage extends StatefulWidget {
  const new({super.key, required this.isDark, required this.onToggleTheme});

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  String _selectedButton = 'None';
  int _selectedChip = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matjary · متجري'),
        actions: [
          // Glass pill toggle, like the theme button on Evolo's onboarding.
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.s12),
            child: GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: IconButton(
                tooltip: widget.isDark ? 'Light mode' : 'Dark mode',
                icon: Icon(
                  widget.isDark ? Icons.light_mode : Icons.dark_mode_outlined,
                ),
                onPressed: widget.onToggleTheme,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.s8,
          AppSpacing.screen,
          AppSpacing.s32,
        ),
        children: [
          Text('Design showcase — S2', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Temporary page for the visual test. '
            'Toggle Light/Dark from the top corner.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Colors'),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s12,
            runSpacing: AppSpacing.s12,
            children: [
              _Swatch('Primary', colors.primary, colors.onPrimary),
              _Swatch('Accent', colors.accent, colors.onAccent),
              _Swatch('Surface', colors.surface, colors.textPrimary),
              _Swatch('Muted', colors.surfaceMuted, colors.textPrimary),
              _Swatch('Error', colors.error, colors.onError),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Typography'),
          const SizedBox(height: AppSpacing.s12),
          Text('Shop everything you need', style: textTheme.headlineLarge),
          Text('تسوق كل اللي تحتاجه', style: textTheme.headlineLarge),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Body text in Outfit, with Readex Pro fallback for Arabic: '
            'منتجات أصلية وتوصيل سريع لكل المحافظات.',
            style: textTheme.bodyMedium,
          ),
          Text(
            'Caption / secondary text · نص ثانوي',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Buttons & chips'),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              FilledButton(
                onPressed: () => setState(() => _selectedButton = 'Primary'),
                child: const Text('Primary'),
              ),
              const SizedBox(width: AppSpacing.s12),
              OutlinedButton(
                onPressed: () => setState(() => _selectedButton = 'Secondary'),
                child: const Text('Secondary'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text('Pressed: $_selectedButton', style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            children: [
              for (final (index, label) in [
                'All',
                'Fashion',
                'Electronics',
              ].indexed)
                ChoiceChip(
                  label: Text(label),
                  selected: _selectedChip == index,
                  onSelected: (_) => setState(() => _selectedChip = index),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Input'),
          const SizedBox(height: AppSpacing.s12),
          const TextField(
            decoration: InputDecoration(
              hintText: 'Search products · ابحث عن منتج',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Product card (placeholder)'),
          const SizedBox(height: AppSpacing.s12),
          const _ProductPlaceholder(),
          const SizedBox(height: AppSpacing.s24),
          const _SectionTitle('Glass surface'),
          const SizedBox(height: AppSpacing.s12),
          const _GlassDemo(),
          const SizedBox(height: AppSpacing.s16),
          FilledButton.tonalIcon(
            onPressed: () => showGlassSheet<void>(
              context,
              builder: (sheetContext) => Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSpacing.s8,
                  AppSpacing.screen,
                  AppSpacing.s24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Glass sheet · ورقة زجاجية',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Same frosted glass as Evolo: half tint over a '
                      'light barrier, page blurred behind.',
                      style: Theme.of(sheetContext).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
            icon: const Icon(Icons.vertical_align_top),
            label: const Text('Open glass sheet'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _Swatch extends StatelessWidget {
  const new(this.label, this.color, this.onColor);

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 64,
      alignment: AlignmentDirectional.bottomStart,
      padding: const EdgeInsetsDirectional.all(AppSpacing.s8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: context.colors.surfaceMuted),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: onColor),
      ),
    );
  }
}

/// A clearly-labelled visual placeholder, not fake product data.
class _ProductPlaceholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 140,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: Icon(
                    Icons.image_outlined,
                    size: 48,
                    color: colors.textSecondary,
                  ),
                ),
                PositionedDirectional(
                  top: AppSpacing.s8,
                  start: AppSpacing.s8,
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: AppSpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      'Offer',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Text('Product placeholder', style: textTheme.titleMedium),
            Text('اسم المنتج هنا', style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'EGP —',
              style: textTheme.titleMedium?.copyWith(color: colors.textAccent),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glass floating over a colored backdrop, like the future buy bar and
/// tracking card.
class _GlassDemo extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 180,
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      alignment: AlignmentDirectional.bottomCenter,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.primary, colors.accent],
        ),
      ),
      child: GlassSurface(
        // Modal tint, like Evolo's sheets, so the blur actually shows.
        tintAlpha: modalGlassTintAlpha,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        child: Row(
          children: [
            Icon(Icons.shopping_bag_outlined, color: colors.textAccent),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                'Floating glass bar · شريط زجاجي عايم',
                style: textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
