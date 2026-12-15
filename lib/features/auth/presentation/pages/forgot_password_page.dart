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

/// Request the password-recovery code. The wording does not reveal
/// whether the email has an account; either way the code-entry
/// screen opens next.
class ForgotPasswordPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().clearFeedback();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.read<AuthCubit>().requestPasswordReset(_emailController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.notice != current.notice &&
          current.notice == AuthNotice.passwordResetEmailSent,
      listener: (context, state) => context.go(
        AppRoutes.resetPasswordLocation(_emailController.text.trim()),
      ),
      builder: (context, state) {
        final sent = state.notice == AuthNotice.passwordResetEmailSent;
        return AuthScaffold(
          title: l10n.authForgotTitle,
          subtitle: l10n.authForgotSubtitle,
          form: [
            if (state.failure != null) ...[
              AuthBanner(message: state.failure!.localized(l10n)),
              const SizedBox(height: AppSpacing.s16),
            ],
            if (sent) ...[
              AuthBanner(message: l10n.authResetEmailSent, isError: false),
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
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    enabled: !state.isSubmitting,
                    validator: (value) => AuthValidators.email(l10n, value),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  AuthSubmitButton(
                    label: l10n.sendResetCode,
                    isLoading: state.isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ],
          footer: [
            TextButton(
              onPressed: state.isSubmitting
                  ? null
                  : () => context.go(AppRoutes.login),
              child: Text(l10n.backToSignIn),
            ),
          ],
        );
      },
    );
  }
}
