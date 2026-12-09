import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/preferences/domain/entities/app_preferences.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:matjary/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/auth/presentation/auth_validators.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/auth/presentation/failure_message.dart';

/// The profile tab: the account section (guest prompt, or the signed-in
/// profile with basic editing and sign-out) above the device settings,
/// which guests can use too. Addresses and the fuller profile land in
/// S14.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            (previous.notice != current.notice &&
                current.notice == AuthNotice.profileSaved) ||
            // Failures only while signed in (profile save, sign-out):
            // a guest's login failure is the login screen's banner,
            // not a snackbar from the profile underneath it.
            (previous.failure != current.failure &&
                current.failure != null &&
                current.isSignedIn),
        listener: (context, state) {
          final message = state.notice == AuthNotice.profileSaved
              ? l10n.profileSaved
              : state.failure?.localized(l10n);
          if (message == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
        builder: (context, authState) {
          return ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s8,
              AppSpacing.screen,
              AppSpacing.s32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              if (authState.isSignedIn)
                _AccountSection(state: authState)
              else
                const _GuestSection(),
              const SizedBox(height: AppSpacing.s24),
              const _SettingsSection(),
            ],
          );
        },
      ),
    );
  }
}

/// Guests keep browsing; the account is an invitation, not a wall.
class _GuestSection extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.person_outline, size: 40, color: colors.textSecondary),
            const SizedBox(height: AppSpacing.s12),
            Text(
              l10n.profileGuestTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              l10n.profileGuestBody,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s16),
            FilledButton(
              onPressed: () => context.push(
                AppRoutes.loginLocation(returnTo: AppRoutes.profile),
              ),
              child: Text(l10n.signIn),
            ),
            const SizedBox(height: AppSpacing.s12),
            OutlinedButton(
              onPressed: () => context.push(AppRoutes.register),
              child: Text(l10n.createAccount),
            ),
          ],
        ),
      ),
    );
  }
}

/// The signed-in account: identity header, the basic profile form
/// (name + phone, saved to the `profiles` row), and sign-out.
class _AccountSection extends StatefulWidget {
  const new({required this.state});

  final AuthState state;

  @override
  State<_AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<_AccountSection> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  /// The profile values the controllers were last filled from, so a
  /// reload does not overwrite what the user is typing.
  String? _filledFrom;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _fillFromProfile() {
    final profile = widget.state.profile;
    if (profile == null) return;
    final key = '${profile.id}|${profile.fullName}|${profile.phone}';
    if (_filledFrom == key) return;
    _filledFrom = key;
    _nameController.text = profile.fullName ?? '';
    _phoneController.text = profile.phone ?? '';
  }

  Future<void> _confirmSignOut() async {
    final l10n = context.l10n;
    final cubit = context.read<AuthCubit>();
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
                l10n.signOutConfirmTitle,
                style: Theme.of(dialogContext).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.signOutConfirmBody,
                style: Theme.of(dialogContext).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.signOut),
              ),
              const SizedBox(height: AppSpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed ?? false) await cubit.signOut();
  }

  @override
  Widget build(BuildContext context) {
    _fillFromProfile();
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final state = widget.state;
    final profile = state.profile;
    final displayName =
        profile?.displayName ?? state.user?.fullName ?? state.user?.email ?? '';
    final email = profile?.email ?? state.user?.email ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: Text(
                    displayName.isEmpty
                        ? '?'
                        : displayName.characters.first.toUpperCase(),
                    style: textTheme.titleLarge?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        email,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        if (profile == null && state.profileStatus == ProfileStatus.loading)
          const Padding(
            padding: EdgeInsetsDirectional.all(AppSpacing.s24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (profile == null && state.profileStatus == ProfileStatus.error)
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.profileLoadError, style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.s12),
                  OutlinedButton(
                    onPressed: () =>
                        unawaited(context.read<AuthCubit>().loadProfile()),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          )
        else if (profile != null)
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.editProfile, style: textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.s16),
                    TextFormField(
                      controller: _nameController,
                      enabled: !state.isSavingProfile,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      validator: (value) => AuthValidators.name(l10n, value),
                      decoration: InputDecoration(
                        labelText: l10n.fullName,
                        hintText: l10n.fullNameHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !state.isSavingProfile,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: InputDecoration(
                        labelText: l10n.phone,
                        hintText: l10n.phoneHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    FilledButton(
                      onPressed: state.isSavingProfile
                          ? null
                          : () {
                              if (!(_formKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              unawaited(
                                context.read<AuthCubit>().updateProfile(
                                  fullName: _nameController.text,
                                  phone: _phoneController.text,
                                ),
                              );
                            },
                      child: state.isSavingProfile
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.saveChanges),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.s16),
        OutlinedButton.icon(
          onPressed: state.isSubmitting
              ? null
              : () => unawaited(_confirmSignOut()),
          icon: const Icon(Icons.logout),
          label: Text(l10n.signOut),
        ),
      ],
    );
  }
}

/// Language and theme, saved on the device (S3), for guests and
/// signed-in users alike.
class _SettingsSection extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return BlocBuilder<PreferencesCubit, PreferencesState>(
      builder: (context, state) {
        final cubit = context.read<PreferencesCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.settingsTitle, style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.s16),
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SettingLabel(icon: Icons.language, label: l10n.language),
                    const SizedBox(height: AppSpacing.s12),
                    SegmentedButton<AppLanguage>(
                      segments: [
                        ButtonSegment(
                          value: AppLanguage.arabic,
                          label: Text(l10n.languageArabic),
                        ),
                        ButtonSegment(
                          value: AppLanguage.english,
                          label: Text(l10n.languageEnglish),
                        ),
                      ],
                      selected: {state.language},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) =>
                          unawaited(cubit.setLanguage(selection.first)),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Divider(color: colors.surfaceMuted, height: 1),
                    const SizedBox(height: AppSpacing.s24),
                    _SettingLabel(
                      icon: Icons.brightness_6_outlined,
                      label: l10n.theme,
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    SegmentedButton<AppThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: AppThemeMode.system,
                          label: Text(l10n.themeSystem),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.light,
                          label: Text(l10n.themeLight),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.dark,
                          label: Text(l10n.themeDark),
                        ),
                      ],
                      selected: {state.preferences.themeMode},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) =>
                          unawaited(cubit.setThemeMode(selection.first)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A settings row label: a soft icon tile beside the setting name,
/// so the card reads as structured rows instead of loose chips.
class _SettingLabel extends StatelessWidget {
  const new({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppSpacing.s12),
          ),
          child: Icon(icon, size: 20, color: colors.textAccent),
        ),
        const SizedBox(width: AppSpacing.s12),
        Text(label, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
