import 'package:flutter/material.dart';

import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/kpi_tile.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/attendance_models.dart';

/// Colour for an attendance status, by code first and tone second.
Color attendanceColor(BuildContext context, StatusInfo status) {
  final palette = context.palette;
  final code = status.code.toLowerCase();
  if (code.contains('present') || code.contains('on-time') || code.contains('ontime')) return palette.success;
  if (code.contains('absent')) return palette.danger;
  if (code.contains('half') || code.contains('late')) return palette.warning;
  if (code.contains('leave')) return palette.kpiAt(1);
  if (code.contains('holiday') || code.contains('off') || code.contains('weekend')) return palette.info;
  return palette.tone(status.tone);
}

IconData attendanceIcon(StatusInfo status) {
  final code = status.code.toLowerCase();
  if (code.contains('present') || code.contains('on-time')) return Icons.check_circle_rounded;
  if (code.contains('absent')) return Icons.cancel_outlined;
  if (code.contains('half') || code.contains('late')) return Icons.hourglass_bottom_rounded;
  if (code.contains('leave')) return Icons.beach_access_outlined;
  if (code.contains('holiday') || code.contains('off')) return Icons.event_busy_outlined;
  return Icons.radio_button_unchecked;
}

/// One day: icon, date, status · check-in · check-out, and the badge chip.
class AttendanceDayRow extends StatelessWidget {
  const AttendanceDayRow({super.key, required this.day, this.onTap});

  final AttendanceDay day;

  /// Opens the day's detail.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = attendanceColor(context, day.status);
    final details = [
      day.status.name,
      if (day.checkIn != null) 'In ${Fmt.timeOfDay(day.checkIn)}',
      if (day.checkOut != null) 'Out ${Fmt.timeOfDay(day.checkOut)}',
      if (day.worked > Duration.zero) Fmt.hours(day.worked),
    ].where((s) => s.isNotEmpty).join(' · ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(attendanceIcon(day.status), color: color, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Fmt.dayDate(day.date), style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(details, style: theme.textTheme.bodySmall),
                if (day.badge != null && day.badge!.name.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusChip(label: day.badge!.name, color: attendanceColor(context, day.badge!)),
                ],
                for (final exception in day.exceptions)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text('⚠ $exception', style: theme.textTheme.bodySmall?.copyWith(color: context.palette.warning)),
                  ),
              ],
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right_rounded, color: context.palette.textSecondary),
        ],
      ),
      ),
    );
  }
}

/// Server KPI tiles in the outlined Attendance style.
class AttendanceKpiGrid extends StatelessWidget {
  const AttendanceKpiGrid({super.key, required this.kpis});

  final List<Kpi> kpis;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return KpiGrid(children: [
      for (final kpi in kpis)
        KpiTile(
          outlined: true,
          label: kpi.title,
          value: kpi.value,
          unit: kpi.unit,
          icon: iconForKpi(kpi.key),
          color: _kpiColor(palette, kpi),
          unavailableReason: kpi.unavailableReason,
        ),
    ]);
  }

  static Color _kpiColor(AppPalette palette, Kpi kpi) {
    final k = kpi.key.toLowerCase();
    if (k.contains('present')) return palette.success;
    if (k.contains('absent')) return palette.danger;
    if (k.contains('half') || k.contains('late')) return palette.warning;
    if (k.contains('holiday')) return palette.info;
    return palette.tone(kpi.tone);
  }
}
