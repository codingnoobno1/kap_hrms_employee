import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/hr_logo.dart';
import 'cubit/sign_in_cubit.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => SignInCubit(sl()),
        child: const SignInView(),
      );
}

/// The sign-in form. Public so widget tests can pump it with a mocked cubit.
class SignInView extends StatefulWidget {
  const SignInView({super.key});

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final _userName = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _userName.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<SignInCubit>().submit(userName: _userName.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              // Centre on tall screens, scroll on short ones / with the keyboard up.
              constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.xl * 2),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: BlocBuilder<SignInCubit, SignInState>(
                    builder: (context, state) => AutofillGroup(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: HrLogoMark(size: 88)),
                          const SizedBox(height: AppSpacing.sm),
                          Text.rich(
                            const TextSpan(children: [
                              TextSpan(text: 'HR ', style: TextStyle(fontWeight: FontWeight.w800)),
                              TextSpan(text: 'Management'),
                            ]),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall,
                          ),
                          Text(
                            'Kapsons recruitment and people workspace',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          Text('Welcome back', style: theme.textTheme.titleLarge),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Sign in with your HR account.',
                            style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppTextField(
                            controller: _userName,
                            label: 'Username',
                            prefixIcon: Icons.person_outline,
                            enabled: !state.isSubmitting,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppTextField(
                            controller: _password,
                            label: 'Password',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            enabled: !state.isSubmitting,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => _submit(),
                          ),
                          if (state.errorMessage != null) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: palette.danger.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.error_outline_rounded, color: palette.danger, size: 20),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(state.errorMessage!, style: TextStyle(color: palette.danger)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          AppPrimaryButton(
                            label: 'Sign in',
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
        ),
      ),
    );
  }
}
