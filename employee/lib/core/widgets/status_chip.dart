import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// A small coloured pill for a status (`On Time`, `Pending`, `Approved`).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone, this.color});

  final String label;

  /// Server tone key; ignored when [color] is given.
  final String? tone;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.palette.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w700),
      ),
    );
  }
}
