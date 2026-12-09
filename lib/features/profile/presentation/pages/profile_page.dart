import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:matjary/core/theme/app_spacing.dart';

/// The profile tab. Account data lands in S5/S14; for now it carries
/// the real device settings (language, theme) so guests can switch
/// both before sign-in exists.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: BlocBuilder<PreferencesCubit, PreferencesState>(
        builder: (context, state) {
          final cubit = context.read<PreferencesCubit>();
          return ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s8,
              AppSpacing.screen,
              AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(l10n.settingsTitle, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.s16),
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.language, style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.s12),
                      Wrap(
                        spacing: AppSpacing.s8,
                        children: [
                          ChoiceChip(
                            label: Text(l10n.languageArabic),
                            selected: state.language == AppLanguage.arabic,
                            onSelected: (_) => unawaited(
                              cubit.setLanguage(AppLanguage.arabic),
                            ),
                          ),
                          ChoiceChip(
                            label: Text(l10n.languageEnglish),
                            selected: state.language == AppLanguage.english,
                            onSelected: (_) => unawaited(
                              cubit.setLanguage(AppLanguage.english),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      Text(l10n.theme, style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.s12),
                      Wrap(
                        spacing: AppSpacing.s8,
                        children: [
                          for (final (mode, label) in [
                            (AppThemeMode.system, l10n.themeSystem),
                            (AppThemeMode.light, l10n.themeLight),
                            (AppThemeMode.dark, l10n.themeDark),
                          ])
                            ChoiceChip(
                              label: Text(label),
                              selected: state.preferences.themeMode == mode,
                              onSelected: (_) =>
                                  unawaited(cubit.setThemeMode(mode)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
