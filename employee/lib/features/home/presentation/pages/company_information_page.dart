import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';

/// Company Information, as the working employee walkthrough opens it from Home:
/// about, snapshot, values, contact, and the public links.
class CompanyInformationPage extends StatelessWidget {
  const CompanyInformationPage({super.key});

  static final _website = Uri.parse('https://www.kapsons.com');
  static final _infoMail = Uri.parse('mailto:info@kapsons.com');
  static final _hrMail = Uri.parse('mailto:hr@kapsons.com');
  static final _phone = Uri.parse('tel:+911724000111');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(title: const Text('Company Information')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
        children: [
          AppCard(
            color: palette.surfaceMuted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About KAPSONS', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Kapsons is a retail fashion house — door to global fashion — with stores across the region. '
                  'This workspace is where employees see attendance, leave, pay and the people they work with.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Company snapshot', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          const _StatGrid(stats: [
            (Icons.groups_outlined, '250+', 'Employees'),
            (Icons.storefront_outlined, '5', 'Offices'),
            (Icons.public_outlined, '8', 'Countries'),
            (Icons.handshake_outlined, '500+', 'Clients'),
          ]),
          const SizedBox(height: AppSpacing.lg),
          Text('Our core values', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          const _ValueCard(icon: Icons.lightbulb_outline, title: 'Innovation', body: 'Constantly improving and creating what the stores and the people in them need next.'),
          const _ValueCard(icon: Icons.diamond_outlined, title: 'Integrity', body: 'Honest with customers, partners and each other.'),
          const _ValueCard(icon: Icons.verified_outlined, title: 'Quality', body: 'Striving for quality in everything we do. Delivering the product and the service people come back for.'),
          const _ValueCard(icon: Icons.rocket_launch_outlined, title: 'Growth', body: 'Helping people in the business reach further, and helping the stores scale with confidence.'),
          const SizedBox(height: AppSpacing.md),
          Text('Contact information', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          _ContactRow(label: 'Website', value: 'www.kapsons.com', onTap: () => _open(_website)),
          _ContactRow(label: 'Email', value: 'info@kapsons.com', onTap: () => _open(_infoMail)),
          _ContactRow(label: 'Phone', value: '+91-172-4000111', onTap: () => _open(_phone)),
          _ContactRow(label: 'HR Email', value: 'hr@kapsons.com', onTap: () => _open(_hrMail)),
          const SizedBox(height: AppSpacing.lg),
          Text('Quick links', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _LinkButton(icon: Icons.language, label: 'Website', onTap: () => _open(_website)),
              _LinkButton(icon: Icons.work_outline, label: 'Careers', onTap: () => _open(_website)),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _open(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.stats});

  final List<(IconData, String, String)> stats;

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.6,
        children: [
          for (final (icon, value, label) in stats)
            AppCard(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: context.palette.textSecondary),
                  const SizedBox(height: AppSpacing.xs),
                  Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textSecondary)),
                ],
              ),
            ),
        ],
      );
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          color: context.palette.surfaceMuted,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: context.palette.textSecondary),
              const SizedBox(height: AppSpacing.xs),
              Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xxs),
              Text(body, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textSecondary, height: 1.35)),
            ],
          ),
        ),
      );
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.palette.textSecondary)),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 18), label: Text(label));
}
