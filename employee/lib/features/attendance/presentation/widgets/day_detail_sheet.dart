import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/attendance_models.dart';
import 'attendance_widgets.dart';

/// EMP-021 Day detail: one day's status, times, punches and exceptions, with a way to ask
/// for a correction. [day] is `null` for a date with nothing recorded.
Future<void> showDayDetail(
  BuildContext context, {
  required DateTime date,
  AttendanceDay? day,
  bool allowCorrection = true,
}) =>
    showAppSheet<void>(
      context,
      title: Fmt.dayDate(date),
      child: DayDetailView(date: date, day: day, allowCorrection: allowCorrection),
    );

class DayDetailView extends StatelessWidget {
  const DayDetailView({super.key, required this.date, this.day, this.allowCorrection = true});

  final DateTime date;
  final AttendanceDay? day;
  final bool allowCorrection;

  /// Corrections are for days that have happened.
  bool get _canCorrect {
    final now = DateTime.now();
    return allowCorrection && !DateTime(date.year, date.month, date.day).isAfter(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final d = day;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (d == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text('Nothing was recorded for this day.', style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary)),
            )
          else ...[
            Row(
              children: [
                Icon(attendanceIcon(d.status), color: attendanceColor(context, d.status), size: 28),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(d.status.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                if (d.badge != null && d.badge!.name.isNotEmpty) StatusChip(label: d.badge!.name, color: attendanceColor(context, d.badge!)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(color: palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Column(
                children: [
                  _Row('Check-in', d.checkIn == null ? '—' : Fmt.timeOfDay(d.checkIn)),
                  _Row('Check-out', d.checkOut == null ? '—' : Fmt.timeOfDay(d.checkOut)),
                  _Row('Worked', d.worked > Duration.zero ? Fmt.hours(d.worked) : '—'),
                  if (d.expected > Duration.zero) _Row('Expected', Fmt.hours(d.expected)),
                  if (d.shiftCode != null && d.shiftCode!.isNotEmpty) _Row('Shift', d.shiftCode!),
                ],
              ),
            ),
            if (d.punches.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text('Punches', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              for (final p in d.punches)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(p.isIn ? Icons.login_rounded : Icons.logout_rounded, size: 18, color: p.isIn ? palette.success : palette.textSecondary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          [
                            '${p.isIn ? 'In' : 'Out'} ${Fmt.time(p.occurredAt)}',
                            if (p.source.isNotEmpty) p.source,
                            if (p.location != null && p.location!.isNotEmpty) p.location!,
                          ].join(' · '),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (d.exceptions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              for (final e in d.exceptions)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text('⚠ $e', style: theme.textTheme.bodySmall?.copyWith(color: palette.warning)),
                ),
            ],
          ],
          if (_canCorrect) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              icon: const Icon(Icons.build_outlined, size: 18),
              label: const Text('Request a correction'),
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push(Routes.requestCorrection, extra: DateTime(date.year, date.month, date.day));
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: context.palette.textSecondary))),
          Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
