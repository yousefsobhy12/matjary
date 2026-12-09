import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

/// Temporary design showcase (S2), now localized (S3): tokens,
/// typography, buttons, a product card placeholder and a floating
/// glass surface, in Arabic/English and Light/Dark.
///
/// Replaced by the real home screen in S6. The only controls are the
/// language/theme toggles and small selection demos, so nothing here
/// is a dead button pretending to be a feature.
class StartPage extends StatefulWidget {
  const new({super.key});

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  String? _selectedButton;
  int _selectedChip = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final preferences = context.watch<PreferencesCubit>().state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cubit = context.read<PreferencesCubit>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          // Glass pill toggles, like Evolo's onboarding top row: the
          // language one flips the whole direction live.
          GlassSurface(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: TextButton(
              onPressed: () => unawaited(cubit.toggleLanguage()),
              child: Text(
                preferences.language == AppLanguage.arabic ? 'EN' : 'العربية',
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.s12),
            child: GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: IconButton(
                tooltip: l10n.themeToggleTooltip,
                icon: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode_outlined,
                ),
                onPressed: () => unawaited(
                  cubit.setThemeMode(
                    isDark ? AppThemeMode.light : AppThemeMode.dark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.s8,
          AppSpacing.screen,
          AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(l10n.showcaseTitle, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.s4),
          Text(l10n.showcaseSubtitle, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.s24),
          _SectionTitle(l10n.showcaseColors),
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
          _SectionTitle(l10n.showcaseTypography),
          const SizedBox(height: AppSpacing.s12),
          Text(l10n.showcaseHeadline, style: textTheme.headlineLarge),
          const SizedBox(height: AppSpacing.s8),
          Text(l10n.showcaseBody, style: textTheme.bodyMedium),
          Text(l10n.showcaseCaption, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.s24),
          _SectionTitle(l10n.showcaseButtons),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              FilledButton(
                onPressed: () =>
                    setState(() => _selectedButton = l10n.showcasePrimary),
                child: Text(l10n.showcasePrimary),
              ),
              const SizedBox(width: AppSpacing.s12),
              OutlinedButton(
                onPressed: () =>
                    setState(() => _selectedButton = l10n.showcaseSecondary),
                child: Text(l10n.showcaseSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.showcasePressed(_selectedButton ?? l10n.showcaseNone),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            children: [
              for (final (index, label) in [
                l10n.showcaseAll,
                l10n.showcaseFashion,
                l10n.showcaseElectronics,
              ].indexed)
                ChoiceChip(
                  label: Text(label),
                  selected: _selectedChip == index,
                  onSelected: (_) => setState(() => _selectedChip = index),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          _SectionTitle(l10n.showcaseInput),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          _SectionTitle(l10n.showcaseProductCard),
          const SizedBox(height: AppSpacing.s12),
          const _ProductPlaceholder(),
          const SizedBox(height: AppSpacing.s24),
          _SectionTitle(l10n.showcaseGlass),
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
                      l10n.showcaseSheetTitle,
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      l10n.showcaseSheetBody,
                      style: Theme.of(sheetContext).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(l10n.close),
                    ),
                  ],
                ),
              ),
            ),
            icon: const Icon(Icons.vertical_align_top),
            label: Text(l10n.showcaseOpenSheet),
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
    final l10n = context.l10n;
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
                      l10n.showcaseOffer,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(l10n.showcaseProductName, style: textTheme.titleMedium),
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
    final l10n = context.l10n;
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
              child: Text(l10n.showcaseGlassBar, style: textTheme.titleMedium),
            ),
          ],
        ),
      ),
    );
  }
}
