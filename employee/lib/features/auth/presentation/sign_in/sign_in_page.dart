import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/storage/preferences_store.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import 'cubit/sign_in_cubit.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => SignInCubit(sl(), sl.isRegistered<PreferencesStore>() ? sl<PreferencesStore>() : null),
        child: const SignInView(),
      );
}

/// Unified sign-in form matching reference `34-login.png` for Admin/HR, Employee, and Candidate
/// temporary onboarding logins. Public so widget tests can pump it with a mocked cubit.
class SignInView extends StatefulWidget {
  const SignInView({super.key});

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final _userName = TextEditingController();
  final _password = TextEditingController();
  String _company = 'Kapsons';
  String _profile = 'Admin';
  bool _rememberMe = false;
  bool _obscurePassword = true;

  static const _companies = <String, String>{
    'Kapsons': 'kapson',
    'Kapsons Retail': 'kapson',
    'Kapsons Group': 'kapson',
  };

  static const _profiles = <String>['Admin', 'Employee'];

  @override
  void initState() {
    super.initState();
    _restoreRemembered();
  }

  Future<void> _restoreRemembered() async {
    if (!sl.isRegistered<PreferencesStore>()) return;
    final prefs = sl<PreferencesStore>();
    final savedUser = await prefs.read(SignInCubit.rememberedUserKey);
    final savedProfile = await prefs.read(SignInCubit.rememberedProfileKey);
    if (!mounted) return;
    setState(() {
      if (savedUser != null && savedUser.isNotEmpty) {
        _userName.text = savedUser;
        _rememberMe = true;
      }
      if (savedProfile != null && _profiles.contains(savedProfile)) {
        _profile = savedProfile;
      }
    });
  }

  @override
  void dispose() {
    _userName.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<SignInCubit>().submit(
          userName: _userName.text,
          password: _password.text,
          tenant: _companies[_company] ?? 'kapson',
          profile: _profile,
          rememberMe: _rememberMe,
        );
  }

  void _showForgotPassword() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Forgot Password?'),
        content: const Text(
          'Contact Kapsons HR to reset your password or re-issue your temporary onboarding credentials.\n\nEmail: hr-support@kapsons.com',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    InputDecoration fieldDecoration({String? hint, Widget? suffix}) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: theme.colorScheme.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.accent, width: 1.5),
          ),
          suffixIcon: suffix,
        );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: (constraints.maxHeight - AppSpacing.lg * 2).clamp(0, double.infinity)),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: BlocBuilder<SignInCubit, SignInState>(
                    builder: (context, state) => AutofillGroup(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'KAPSONS',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                            ),
                          ),
                          Text(
                            'DOOR TO GLOBAL FASHION',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            'Login',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: palette.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const _FieldLabel('Company'),
                          const SizedBox(height: AppSpacing.xs),
                          DropdownButtonFormField<String>(
                            initialValue: _company,
                            isExpanded: true,
                            decoration: fieldDecoration(),
                            items: [
                              for (final name in _companies.keys)
                                DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: state.isSubmitting
                                ? null
                                : (value) {
                                    if (value != null) setState(() => _company = value);
                                  },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Username'),
                          const SizedBox(height: AppSpacing.xs),
                          TextField(
                            key: const Key('sign_in_username'),
                            controller: _userName,
                            enabled: !state.isSubmitting,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            decoration: fieldDecoration(hint: 'Enter username, temp ID or email'),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Password'),
                          const SizedBox(height: AppSpacing.xs),
                          TextField(
                            key: const Key('sign_in_password'),
                            controller: _password,
                            enabled: !state.isSubmitting,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => _submit(),
                            decoration: fieldDecoration(
                              hint: 'Enter your password',
                              suffix: IconButton(
                                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('User Profile'),
                          const SizedBox(height: AppSpacing.xs),
                          DropdownButtonFormField<String>(
                            initialValue: _profile,
                            isExpanded: true,
                            decoration: fieldDecoration(),
                            items: [
                              for (final p in _profiles)
                                DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: state.isSubmitting
                                ? null
                                : (value) {
                                    if (value != null) setState(() => _profile = value);
                                  },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                onTap: state.isSubmitting ? null : () => setState(() => _rememberMe = !_rememberMe),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _rememberMe,
                                        onChanged: state.isSubmitting
                                            ? null
                                            : (v) => setState(() => _rememberMe = v ?? false),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text('Remember Me', style: theme.textTheme.bodyMedium),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: state.isSubmitting ? null : _showForgotPassword,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  foregroundColor: palette.accent,
                                ),
                                child: const Text('Forgot Password?'),
                              ),
                            ],
                          ),
                          if (state.errorMessage != null) ...[
                            const SizedBox(height: AppSpacing.md),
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
                          const SizedBox(height: AppSpacing.lg),
                          AppPrimaryButton(
                            label: 'Login',
                            loading: state.isSubmitting,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Shortlisted candidate? Log in with your temp ID & password to start onboarding.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return RichText(
      text: TextSpan(
        text: text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w500,
            ),
        children: [
          TextSpan(
            text: '*',
            style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
