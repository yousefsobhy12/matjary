import 'dart:async';

import 'package:flutter/services.dart';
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

/// Enter the 6-digit recovery code and choose a new password.
/// Saving signs the recovery session out and lands on sign-in, so
/// the user signs in explicitly with the new password.
class ResetPasswordPage extends StatefulWidget {
  const new({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  static const _cooldownSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = _cooldownSeconds;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(
      context.read<AuthCubit>().resetPasswordWithOtp(
        email: widget.email,
        token: _codeController.text,
        newPassword: _passwordController.text,
      ),
    );
  }

  Future<void> _resend() async {
    await context.read<AuthCubit>().requestPasswordReset(widget.email);
    if (!mounted) return;
    if (context.read<AuthCubit>().state.notice ==
        AuthNotice.passwordResetEmailSent) {
      _startCooldown();
    }
  }

  Future<void> _backToSignIn() async {
    await context.read<AuthCubit>().cancelPasswordReset();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.notice != current.notice &&
          current.notice == AuthNotice.passwordUpdated,
      listener: (context, state) => context.go(AppRoutes.login),
      builder: (context, state) {
        return AuthScaffold(
          title: l10n.authResetTitle,
          subtitle: l10n.authResetSubtitle(widget.email),
          form: [
            if (state.failure != null) ...[
              AuthBanner(message: state.failure!.localized(l10n)),
              const SizedBox(height: AppSpacing.s16),
            ],
            if (state.notice == AuthNotice.passwordResetEmailSent) ...[
              AuthBanner(message: l10n.authResetEmailSent, isError: false),
              const SizedBox(height: AppSpacing.s16),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _codeController,
                    enabled: !state.isSubmitting,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(letterSpacing: 8),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: authFieldDecoration(
                      context,
                      label: l10n.authOtpCode,
                      hint: l10n.authOtpCodeHint,
                    ),
                    validator: (value) => (value?.trim().length ?? 0) == 6
                        ? null
                        : l10n.authOtpInvalidLength,
                  ),
                  const SizedBox(height: AppSpacing.s16),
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
          footer: [
            TextButton(
              onPressed: state.isSubmitting || _secondsLeft > 0
                  ? null
                  : () => unawaited(_resend()),
              child: Text(
                _secondsLeft > 0
                    ? l10n.authOtpResendIn(_secondsLeft)
                    : l10n.authOtpResend,
              ),
            ),
            TextButton(
              onPressed: state.isSubmitting
                  ? null
                  : () => unawaited(_backToSignIn()),
              child: Text(l10n.backToSignIn),
            ),
          ],
        );
      },
    );
  }
}
