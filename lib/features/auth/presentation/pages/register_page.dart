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

/// Create an account. Success goes to the email OTP screen; if the
/// backend returns a session immediately, it goes to sign-in instead.
class RegisterPage extends StatefulWidget {
  const new({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().clearFeedback();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.read<AuthCubit>().signUp(
        fullName: _nameController.text,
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
      listenWhen: (previous, current) => previous.notice != current.notice,
      listener: (context, state) {
        if (state.notice == AuthNotice.confirmationRequired) {
          context.go(
            AppRoutes.verifyEmailLocation(
              state.pendingConfirmationEmail ?? _emailController.text.trim(),
            ),
          );
        } else if (state.notice == AuthNotice.accountReady) {
          context.go(AppRoutes.login);
        }
      },
      builder: (context, state) {
        return AuthScaffold(
          title: l10n.authRegisterTitle,
          subtitle: l10n.authRegisterSubtitle,
          form: [
            if (state.failure != null) ...[
              AuthBanner(message: state.failure!.localized(l10n)),
              const SizedBox(height: AppSpacing.s16),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthTextField(
                    controller: _nameController,
                    label: l10n.fullName,
                    hint: l10n.fullNameHint,
                    icon: Icons.person_outline_rounded,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    enabled: !state.isSubmitting,
                    validator: (value) => AuthValidators.name(l10n, value),
                  ),
                  const SizedBox(height: AppSpacing.s16),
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
                    hint: l10n.passwordHint,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !state.isSubmitting,
                    validator: (value) =>
                        AuthValidators.newPassword(l10n, value),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  AuthPasswordField(
                    controller: _confirmController,
                    label: l10n.confirmPassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !state.isSubmitting,
                    validator: (value) => AuthValidators.confirmPassword(
                      l10n,
                      value,
                      _passwordController.text,
                    ),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  AuthSubmitButton(
                    label: l10n.createAccount,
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
                Text(l10n.haveAccount, style: textTheme.bodyMedium),
                TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => context.go(AppRoutes.login),
                  child: Text(l10n.signIn),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
