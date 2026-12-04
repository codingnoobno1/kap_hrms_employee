import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../domain/home_models.dart';

/// The coral identity card: photo (or initials), name, title, department, phone, and a QR
/// code of the employee number that opens larger when tapped.
class IdentityCardView extends StatelessWidget {
  const IdentityCardView({super.key, required this.identity});

  final IdentityCard identity;

  /// Only absolute http(s) addresses; anything else falls back to initials.
  ImageProvider? get _photo {
    final url = identity.avatarUrl?.trim() ?? '';
    return url.startsWith('http://') || url.startsWith('https://') ? NetworkImage(url) : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = context.palette.accent;
    const onAccent = Colors.white;
    final secondary = onAccent.withValues(alpha: 0.88);
    final photo = _photo;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          colors: [accent, Color.lerp(accent, Colors.black, 0.12)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            foregroundImage: photo,
            onForegroundImageError: photo == null ? null : (_, _) {},
            child: Text(
              Fmt.initials(identity.displayName),
              style: theme.textTheme.titleMedium?.copyWith(color: accent, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identity.displayName.isEmpty ? 'Employee' : identity.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(color: onAccent, fontWeight: FontWeight.w700),
                ),
                if (identity.jobTitle != null || identity.department != null)
                  Text(
                    [identity.jobTitle, identity.department].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                  ),
                if (identity.phone != null && identity.phone!.isNotEmpty)
                  Text(identity.phone!, style: theme.textTheme.bodySmall?.copyWith(color: secondary)),
              ],
            ),
          ),
          if (identity.employeeNumber.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Semantics(
              button: true,
              label: 'Show my QR code',
              child: GestureDetector(
                onTap: () => showEmployeeQr(context, identity),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.sm)),
                      child: QrImageView(
                        data: identity.employeeNumber,
                        size: 44,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(identity.employeeNumber, style: theme.textTheme.labelSmall?.copyWith(color: secondary)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The employee number as a large QR code, for scanning at a desk or gate.
Future<void> showEmployeeQr(BuildContext context, IdentityCard identity) => showAppSheet<void>(
      context,
      title: 'My QR code',
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: QrImageView(data: identity.employeeNumber, size: 220, backgroundColor: Colors.white),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              identity.displayName.isEmpty ? 'Employee' : identity.displayName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(identity.employeeNumber, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
