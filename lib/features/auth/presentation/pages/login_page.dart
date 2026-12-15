import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/auth/presentation/auth_validators.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_state.dart';
import 'package:matjary/features/auth/presentation/failure_message.dart';
import 'package:matjary/features/auth/presentation/widgets/auth_widgets.dart';

/// Sign-in. [returnTo]
/// is where a route guard sent the guest from; after sign-in they land
/// back there instead of on the profile.
class LoginPage extends StatefulWidget {
  const new({super.key, this.returnTo});

  final String? returnTo;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notice = context.read<AuthCubit>().state.notice;
      if (notice != AuthNotice.emailVerified &&
          notice != AuthNotice.accountReady &&
          notice != AuthNotice.passwordUpdated) {
        context.read<AuthCubit>().clearFeedback();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.read<AuthCubit>().signIn(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == AuthStatus.signedIn,
      listener: (context, state) {
        context.go(
          AppRoutes.safeReturnTo(widget.returnTo) ?? AppRoutes.profile,
        );
      },
      builder: (context, state) {
        return AuthScaffold(
          title: l10n.authLoginTitle,
          subtitle: l10n.authLoginSubtitle,
          form: [
            if (state.failure != null) ...[
              AuthBanner(message: state.failure!.localized(l10n)),
              const SizedBox(height: AppSpacing.s16),
            ],
            if (state.notice == AuthNotice.emailVerified) ...[
              AuthBanner(message: l10n.authEmailVerified, isError: false),
              const SizedBox(height: AppSpacing.s16),
            ],
            if (state.notice == AuthNotice.accountReady) ...[
              AuthBanner(message: l10n.authAccountReady, isError: false),
              const SizedBox(height: AppSpacing.s16),
            ],
            if (state.notice == AuthNotice.passwordUpdated) ...[
              AuthBanner(message: l10n.authPasswordUpdated, isError: false),
              const SizedBox(height: AppSpacing.s16),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthTextField(
                    controller: _emailController,
                    label: l10n.email,
                    hint: l10n.emailHint,
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    enabled: !state.isSubmitting,
                    validator: (value) => AuthValidators.email(l10n, value),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  AuthPasswordField(
                    controller: _passwordController,
                    label: l10n.password,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    enabled: !state.isSubmitting,
                    validator: (value) =>
                        AuthValidators.passwordPresent(l10n, value),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: state.isSubmitting
                          ? null
                          : () => context.push(AppRoutes.forgotPassword),
                      child: Text(l10n.forgotPassword),
                    ),
                  ),
                  AuthSubmitButton(
                    label: l10n.signIn,
                    isLoading: state.isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ],
          footer: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.noAccountYet, style: textTheme.bodyMedium),
                TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => context.push(AppRoutes.register),
                  child: Text(l10n.createAccount),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
