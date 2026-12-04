import 'package:flutter/material.dart';

import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_chip.dart';

/// One interview row with a coloured left rule (Home schedule, Interview Status).
class InterviewTile extends StatelessWidget {
  const InterviewTile({super.key, required this.interview, this.onTap, this.now});

  final InterviewItem interview;
  final VoidCallback? onTap;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final past = interview.isPast(now ?? DateTime.now()) && interview.status.isCode('Scheduled');

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: palette.accent, width: 3))),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      interview.candidate.displayName,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  past
                      ? StatusChip(label: 'Past interview', color: palette.accent)
                      : StatusChip(label: interview.status.name, tone: interview.status.tone),
                ],
              ),
              if (interview.jobTitle.isNotEmpty)
                Text(interview.jobTitle, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  _Meta(icon: Icons.calendar_today_outlined, text: Fmt.date(interview.startsAt)),
                  _Meta(icon: Icons.schedule_rounded, text: Fmt.time(interview.startsAt)),
                  if (interview.mode.isNotEmpty) _Meta(icon: Icons.videocam_outlined, text: interview.mode),
                ],
              ),
              if (interview.round.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(interview.round, style: theme.textTheme.labelMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.palette.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
