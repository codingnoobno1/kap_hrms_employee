import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/password_policy.dart';
import '../bloc/auth_bloc.dart';
import 'cubit/change_password_cubit.dart';

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ChangePasswordCubit(sl()),
        child: const ChangePasswordView(),
      );
}

/// The change-password form. Public so widget tests can pump it with a mocked cubit.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Redraw the rule checklist and the match hint as the passwords are typed.
    _next.addListener(_redraw);
    _confirm.addListener(_redraw);
  }

  void _redraw() => setState(() {});

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<ChangePasswordCubit>().submit(
          currentPassword: _current.text,
          newPassword: _next.text,
          confirmPassword: _confirm.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final forced = context.select(
      (AuthBloc bloc) => bloc.state.status == AuthStatus.passwordChangeRequired,
    );
    final mismatch = _confirm.text.isNotEmpty && _confirm.text != _next.text;

    return BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
      listenWhen: (previous, current) => current.status == ChangePasswordStatus.success,
      listener: (context, state) {
        AppSnackbar.success(context, 'Password changed.');
        context.go(Routes.home);
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: const Text('Change password'),
          automaticallyImplyLeading: !forced,
          actions: [
            if (forced)
              TextButton(
                onPressed: state.isSubmitting
                    ? null
                    : () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
                child: const Text('Sign out'),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (forced) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: palette.info.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, color: palette.info, size: 20),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Your account needs a new password before you continue.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      AppTextField(
                        controller: _current,
                        label: 'Current password',
                        isPassword: true,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _next,
                        label: 'New password',
                        isPassword: true,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PasswordRuleChecklist(password: _next.text),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _confirm,
                        label: 'Confirm new password',
                        isPassword: true,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        errorText: mismatch ? 'The passwords do not match.' : null,
                        onSubmitted: (_) => _submit(),
                      ),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(state.errorMessage!, style: TextStyle(color: palette.danger)),
                        for (final error in state.errors)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text('• $error', style: TextStyle(color: palette.danger)),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppPrimaryButton(
                        label: 'Change password',
                        loading: state.isSubmitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Live checklist of the password rules; each line ticks as it is met.
class PasswordRuleChecklist extends StatelessWidget {
  const PasswordRuleChecklist({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rule in PasswordRule.values)
          Builder(builder: (context) {
            final met = rule.isMetBy(password);
            final color = met ? palette.success : palette.textSecondary;
            return Semantics(
              label: '${rule.label}: ${met ? 'met' : 'not met'}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(met ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 16, color: color),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(rule.label, style: TextStyle(color: color))),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
