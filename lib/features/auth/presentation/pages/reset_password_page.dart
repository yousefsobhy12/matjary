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

/// Set a new password after arriving from the recovery email deep
/// link. The router only lets the recovery session reach this page;
/// saving lands the user signed in on their profile.
class ResetPasswordPage extends StatefulWidget {
  const new({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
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
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.read<AuthCubit>().updatePassword(_passwordController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.notice != current.notice &&
          current.notice == AuthNotice.passwordUpdated,
      listener: (context, state) => context.go(AppRoutes.profile),
      builder: (context, state) {
        return AuthScaffold(
          title: l10n.authResetTitle,
          subtitle: l10n.authResetSubtitle,
          children: [
            if (state.failure != null) ...[
              AuthBanner(message: state.failure!.localized(l10n)),
              const SizedBox(height: AppSpacing.s16),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthPasswordField(
                    controller: _passwordController,
                    label: l10n.newPassword,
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
                    label: l10n.resetPasswordAction,
                    isLoading: state.isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
