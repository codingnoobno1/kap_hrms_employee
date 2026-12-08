import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/recruitment_models.dart';

/// Displays the temporary login ID, password, and app download link created when HR
/// shortlists/approves an applicant, with one-tap Copy & Share actions.
Future<void> showShortlistCredentialsDialog(
  BuildContext context,
  OnboardingCredentials credentials,
) =>
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _ShortlistCredentialsDialog(credentials: credentials),
    );

class _ShortlistCredentialsDialog extends StatelessWidget {
  const _ShortlistCredentialsDialog({required this.credentials});

  final OnboardingCredentials credentials;

  String get _shareMessage => '''
Congratulations ${credentials.candidateName}! You have been shortlisted by Kapsons.

Please download the Kapsons App and sign in with your temporary credentials to complete your Employee Onboarding:

App Download: ${credentials.downloadUrl}
Company: Kapsons
Temporary Login ID: ${credentials.loginId}
Email: ${credentials.email}
Temporary Password: ${credentials.temporaryPassword}
''';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: palette.success),
          const SizedBox(width: AppSpacing.sm),
          const Expanded(child: Text('Candidate Shortlisted')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: (credentials.emailSent ? palette.success : palette.warning).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  Icon(
                    credentials.emailSent ? Icons.mark_email_read_outlined : Icons.info_outline_rounded,
                    size: 18,
                    color: credentials.emailSent ? palette.success : palette.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      credentials.emailSent
                          ? 'Onboarding email sent to ${credentials.email}.'
                          : 'Onboarding account created. Share these credentials with the candidate directly.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _CredRow(label: 'Candidate', value: credentials.candidateName),
            _CredRow(label: 'Temp Login ID', value: credentials.loginId, highlight: true),
            _CredRow(label: 'Email', value: credentials.email),
            if (credentials.phone != null && credentials.phone!.isNotEmpty)
              _CredRow(
                label: credentials.smsSent ? 'Phone (SMS Sent ✓)' : 'Phone',
                value: credentials.phone!,
              ),
            _CredRow(label: 'Temp Password', value: credentials.temporaryPassword, highlight: true),
            _CredRow(label: 'App Download', value: credentials.downloadUrl),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy All'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _shareMessage));
            if (context.mounted) {
              AppSnackbar.success(context, 'Onboarding credentials copied to clipboard.');
            }
          },
        ),
        if (credentials.email.isNotEmpty)
          TextButton.icon(
            icon: const Icon(Icons.mail_outline_rounded, size: 18),
            label: const Text('Email'),
            onPressed: () async {
              final uri = Uri(
                scheme: 'mailto',
                path: credentials.email,
                queryParameters: {
                  'subject': 'Kapsons Shortlisted — Android App & Onboarding Credentials',
                  'body': _shareMessage,
                },
              );
              final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (!ok && context.mounted) {
                AppSnackbar.error(context, 'No email app found on this device. Use Copy All or Share.');
              }
            },
          ),
        if (credentials.phone != null && credentials.phone!.isNotEmpty)
          TextButton.icon(
            icon: const Icon(Icons.sms_outlined, size: 18),
            label: const Text('SMS'),
            onPressed: () async {
              final uri = Uri(
                scheme: 'sms',
                path: credentials.phone!,
                queryParameters: {'body': _shareMessage},
              );
              final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (!ok && context.mounted) {
                AppSnackbar.error(context, 'No SMS app found on this device. Use Copy All or Share.');
              }
            },
          ),
        TextButton.icon(
          icon: const Icon(Icons.share_outlined, size: 18),
          label: const Text('Share'),
          onPressed: () => Share.share(_shareMessage, subject: 'Kapsons Employee Onboarding Credentials'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _CredRow extends StatelessWidget {
  const _CredRow({required this.label, required this.value, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: highlight ? palette.card : palette.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: highlight ? palette.accent.withValues(alpha: 0.35) : palette.border),
            ),
            child: SelectableText(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
