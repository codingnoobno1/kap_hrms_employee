import 'package:flutter/material.dart';

import '../../../core/models/common_models.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/hr_widgets.dart';
import 'package:intl/intl.dart';

/// The interview card from references 01, 04 and 09: pale-blue tint, blue left rule,
/// candidate, job, a status pill, date, time and round. Used on Home, Interview Status and
/// the Interview Schedule tab of Notifications.
class InterviewCard extends StatelessWidget {
  const InterviewCard({super.key, required this.interview, this.onTap, this.now});

  final InterviewItem interview;
  final VoidCallback? onTap;
  final DateTime? now;

  static final _date = DateFormat('yyyy-MM-dd');

  /// "Past Interview" for a scheduled interview whose time has gone; otherwise the status.
  static String pillFor(InterviewItem i, DateTime now) {
    final scheduled = i.status.isCode('Scheduled') || i.status.code.isEmpty;
    if (scheduled && i.isPast(now)) return 'Past Interview';
    return i.status.name.isEmpty ? 'Scheduled' : i.status.name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final pill = pillFor(interview, now ?? DateTime.now());
    final when = interview.startsAt;

    return Semantics(
      button: onTap != null,
      label: '${interview.candidate.displayName}, ${interview.jobTitle}, $pill, ${Fmt.date(when)} ${Fmt.time(when)}',
      excludeSemantics: true,
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(border: Border(left: BorderSide(color: palette.accent, width: 3))),
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        interview.candidate.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    HrStatusPill(pill, color: pill == 'Past Interview' ? palette.accent : null),
                  ],
                ),
                if (interview.jobTitle.isNotEmpty)
                  Text(interview.jobTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _Meta(icon: Icons.calendar_month_outlined, text: when == null ? '—' : _date.format(when)),
                    _Meta(icon: Icons.alarm_rounded, text: when == null ? '—' : DateFormat('HH:mm').format(when)),
                  ],
                ),
                if (interview.round.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(interview.round, style: theme.textTheme.labelMedium?.copyWith(color: palette.textPrimary)),
                ],
              ],
            ),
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
          Icon(icon, size: 15, color: HrStatusColors.danger.withValues(alpha: 0.8)),
          const SizedBox(width: AppSpacing.xs),
          Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textPrimary)),
        ],
      );
}
