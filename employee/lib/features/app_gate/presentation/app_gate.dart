import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../data/app_lock_service.dart';
import '../data/app_status_service.dart';
import '../domain/app_status.dart';

/// Sits above every screen (MaterialApp.builder):
///
/// * EMP-005 — blocks the app when it is older than the server accepts, or the server is in
///   maintenance. Checked at launch and each time the app comes back to the front.
/// * EMP-004 — covers the app with an unlock screen when App lock is on: at launch, and when
///   it was in the background for [AppLockService.relockAfter] or longer.
class AppGate extends StatefulWidget {
  const AppGate({super.key, required this.child, required this.statusService, required this.lockService});

  final Widget child;
  final AppStatusService statusService;
  final AppLockService lockService;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> with WidgetsBindingObserver {
  AppStatus _status = const AppStatusOk();
  bool _locked = false;
  bool _authenticating = false;
  bool _checking = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system unlock prompt itself sends the app to the background and back.
    if (_authenticating) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _backgroundedAt == null ? Duration.zero : DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      _checkStatus();
      if (away >= AppLockService.relockAfter) _lockIfEnabled();
    }
  }

  Future<void> _checkStatus() async {
    if (_checking) return;
    _checking = true;
    final status = await widget.statusService.check();
    _checking = false;
    if (mounted && status != _status) setState(() => _status = status);
  }

  Future<void> _lockIfEnabled() async {
    if (!_signedIn) return;
    if (await widget.lockService.isEnabled() && mounted) {
      setState(() => _locked = true);
      _unlock();
    }
  }

  bool get _signedIn => context.read<AuthBloc>().state.status == AuthStatus.authenticated;

  Future<void> _unlock() async {
    if (_authenticating) return;
    _authenticating = true;
    final ok = await widget.lockService.authenticate();
    _authenticating = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (a, b) {
        // A session restored from storage at launch (unknown → authenticated) is locked; one
        // created by signing in has just proved who this is, so it is not asked again.
        if (b.status == AuthStatus.authenticated && a.status == AuthStatus.unknown) _lockIfEnabled();
        return a.status != b.status && b.status != AuthStatus.authenticated;
      },
      listener: (context, state) {
        // Signed out: nothing to protect.
        if (_locked) setState(() => _locked = false);
      },
      child: Stack(
        children: [
          widget.child,
          if (_locked)
            Positioned.fill(
              child: _LockView(
                onUnlock: _unlock,
                onSignOut: () {
                  setState(() => _locked = false);
                  context.read<AuthBloc>().add(const AuthSignOutRequested());
                },
              ),
            ),
          if (_status is AppStatusUpdateRequired)
            Positioned.fill(child: _UpdateRequiredView(status: _status as AppStatusUpdateRequired, onRetry: _checkStatus)),
          if (_status is AppStatusMaintenance)
            Positioned.fill(child: _MaintenanceView(message: (_status as AppStatusMaintenance).message, onRetry: _checkStatus)),
        ],
      ),
    );
  }
}

class _GateScaffold extends StatelessWidget {
  const _GateScaffold({required this.icon, required this.title, required this.message, required this.actions, this.color});

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final c = color ?? palette.accent;
    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                'KAPSONS',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, size: 44, color: c),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.sm),
              Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
              const Spacer(flex: 2),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

class _LockView extends StatelessWidget {
  const _LockView({required this.onUnlock, required this.onSignOut});

  final VoidCallback onUnlock;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => _GateScaffold(
        icon: Icons.fingerprint_rounded,
        title: 'Kapsons HRMS is locked',
        message: 'Use your fingerprint, face or phone PIN to continue.',
        actions: [
          FilledButton.icon(onPressed: onUnlock, icon: const Icon(Icons.lock_open_rounded), label: const Text('Unlock')),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: onSignOut, child: const Text('Sign out instead')),
        ],
      );
}

class _UpdateRequiredView extends StatelessWidget {
  const _UpdateRequiredView({required this.status, required this.onRetry});

  final AppStatusUpdateRequired status;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _GateScaffold(
        icon: Icons.system_update_rounded,
        title: 'Update required',
        message: 'This version (${status.currentVersion}) is no longer supported. '
            'Install version ${status.minimumVersion} or newer to keep using the app.',
        actions: [
          FilledButton.icon(
            onPressed: () => launchUrl(Uri.parse(status.updateUrl), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.download_rounded),
            label: const Text('Get the new version'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: onRetry, child: const Text('I have updated — check again')),
        ],
      );
}

class _MaintenanceView extends StatelessWidget {
  const _MaintenanceView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _GateScaffold(
        icon: Icons.construction_rounded,
        color: context.palette.warning,
        title: 'Back soon',
        message: message,
        actions: [
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Try again')),
        ],
      );
}
