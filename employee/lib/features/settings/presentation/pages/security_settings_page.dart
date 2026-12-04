import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../app_gate/data/app_lock_service.dart';

/// EMP-004 setting: App lock with fingerprint, face or the phone's PIN.
class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key, this.lockService});

  /// For tests; the app uses the registered one.
  final AppLockService? lockService;

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  late final AppLockService _lock = widget.lockService ?? sl<AppLockService>();
  bool? _supported;
  bool _enabled = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final supported = await _lock.isSupported();
    final enabled = await _lock.isEnabled();
    if (mounted) {
      setState(() {
        _supported = supported;
        _enabled = enabled;
      });
    }
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    // Turning it on (or off) needs the same proof as unlocking, so someone holding an
    // unlocked phone cannot change it.
    final ok = await _lock.authenticate(reason: on ? 'Turn on App lock' : 'Turn off App lock');
    if (!mounted) return;
    if (ok) {
      await _lock.setEnabled(on);
      if (!mounted) return;
      setState(() => _enabled = on);
      AppSnackbar.success(context, on ? 'App lock is on.' : 'App lock is off.');
    } else {
      AppSnackbar.error(context, 'Not changed: the phone did not confirm it was you.');
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('App lock')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
          children: [
            AppCard(
              child: Row(
                children: [
                  Icon(Icons.fingerprint_rounded, color: palette.accent, size: 32),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Lock with fingerprint or face', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          _supported == false
                              ? 'This phone has no fingerprint, face or screen lock set up.'
                              : 'Asked when you open the app, and after it has been in the background for 30 seconds.',
                          style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _enabled,
                    onChanged: _supported != true || _busy ? null : _toggle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              "The phone's own PIN or pattern also works if a fingerprint is not recognised. "
              'This setting is kept on this phone only.',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
