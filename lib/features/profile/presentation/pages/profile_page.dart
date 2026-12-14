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
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/core/widgets/glass_surface.dart';
import 'package:matjary/features/auth/presentation/auth_validators.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/auth/presentation/failure_message.dart';
import 'package:matjary/features/checkout/presentation/checkout_validators.dart';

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
          final saved = state.notice == AuthNotice.profileSaved;
          final message = saved
              ? l10n.profileSaved
              : state.failure?.localized(l10n);
          if (message == null) return;
          showAppSnackBar(
            context,
            message: message,
            kind: saved ? AppSnackBarKind.success : AppSnackBarKind.error,
          );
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
              const SizedBox(height: AppSpacing.s16),
              _ProfileEntryCard(
                icon: Icons.location_on_outlined,
                title: l10n.profileAddresses,
                body: l10n.profileAddressesBody,
                onTap: () => context.push(
                  authState.isSignedIn
                      ? AppRoutes.addresses
                      : AppRoutes.loginLocation(returnTo: AppRoutes.addresses),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              _ProfileEntryCard(
                icon: Icons.receipt_long_outlined,
                title: l10n.profileOrders,
                body: l10n.profileOrdersBody,
                onTap: () => context.push(
                  authState.isSignedIn
                      ? AppRoutes.orders
                      : AppRoutes.loginLocation(returnTo: AppRoutes.orders),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              const _SettingsSection(),
            ],
          );
        },
      ),
    );
  }
}

/// A way into an account area (address book, order history).
/// Guests are sent to sign in first and return after, so the
/// entry point is never a dead button.
class _ProfileEntryCard extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

    return MergeSemantics(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: colors.textAccent),
                ),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        body,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: colors.textSecondary,
                  textDirection: Directionality.of(context),
                ),
              ],
            ),
          ),
        ),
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
                      validator: (value) =>
                          CheckoutValidators.phoneOptional(l10n, value),
                      decoration: InputDecoration(
                        labelText: l10n.phone,
                        hintText: l10n.phoneHint,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    TextFormField(
                      initialValue: email,
                      enabled: false,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l10n.email,
                        helperText: l10n.profileEmailHint,
                        suffixIcon: const Icon(Icons.lock_outline),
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
                    Text(l10n.language, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                l10n.languageArabic,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: state.language == AppLanguage.arabic,
                            showCheckmark: false,
                            onSelected: (_) => unawaited(
                              cubit.setLanguage(AppLanguage.arabic),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: ChoiceChip(
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                l10n.languageEnglish,
                                textAlign: TextAlign.center,
                              ),
                            ),
                            selected: state.language == AppLanguage.english,
                            showCheckmark: false,
                            onSelected: (_) => unawaited(
                              cubit.setLanguage(AppLanguage.english),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Text(l10n.theme, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      children: [
                        for (final (index, (mode, label)) in [
                          (AppThemeMode.system, l10n.themeSystem),
                          (AppThemeMode.light, l10n.themeLight),
                          (AppThemeMode.dark, l10n.themeDark),
                        ].indexed) ...[
                          if (index > 0) const SizedBox(width: AppSpacing.s8),
                          Expanded(
                            child: ChoiceChip(
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(label, textAlign: TextAlign.center),
                              ),
                              selected: state.preferences.themeMode == mode,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  unawaited(cubit.setThemeMode(mode)),
                            ),
                          ),
                        ],
                      ],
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
