import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../domain/attendance_models.dart';
import '../cubit/attendance_cubits.dart';
import '../widgets/attendance_widgets.dart';
import '../widgets/day_detail_sheet.dart';

class FullMonthPage extends StatelessWidget {
  const FullMonthPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => FullMonthCubit(sl())..load()),
          BlocProvider(create: (_) => AttendanceReportCubit(sl())),
        ],
        child: const _FullMonthView(),
      );
}

class _FullMonthView extends StatelessWidget {
  const _FullMonthView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FullMonthCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Full month attendance')),
      body: SafeArea(
        top: false,
        child: BlocBuilder<FullMonthCubit, LoadState<AttendanceMonth>>(
          builder: (context, state) => Column(
            children: [
              _MonthStepper(
                label: Fmt.month(cubit.month),
                onPrevious: state.isLoading ? null : cubit.previousMonth,
                onNext: state.isLoading || !cubit.canGoForward ? null : cubit.nextMonth,
              ),
              Expanded(
                child: LoadStateView<AttendanceMonth>(
                  state: state,
                  onRefresh: cubit.refresh,
                  builder: (context, month) => [
                    if (month.kpis.isNotEmpty) ...[
                      AttendanceKpiGrid(kpis: month.kpis),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: _Calendar(month: month),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _Legend(),
                    const SectionHeader('Days'),
                    if (month.days.isEmpty)
                      AppCard(child: Text('No attendance recorded for ${month.label}.'))
                    else
                      AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                        child: Column(
                          children: [
                            for (final (i, day) in month.days.indexed) ...[
                              if (i > 0) const Divider(),
                              AttendanceDayRow(
                                day: day,
                                onTap: () => showDayDetail(context, date: day.date, day: day),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const _ReportActions(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Download report" and "Email report" under the calendar. The cubit calls the API; this widget only shares the file and shows the result.
class _ReportActions extends StatelessWidget {
  const _ReportActions();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final month = context.read<FullMonthCubit>().month;
    Widget spinner(Color c) => SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c));

    return BlocConsumer<AttendanceReportCubit, AttendanceReportState>(
      listenWhen: (previous, next) => previous.file != next.file || previous.email != next.email || previous.error != next.error,
      listener: (context, state) async {
        final file = state.file;
        final email = state.email;
        final error = state.error;
        if (file != null) {
          try {
            await Share.shareXFiles(
              [XFile.fromData(file.bytes, mimeType: file.contentType, name: file.fileName)],
              subject: 'Attendance report',
            );
          } on Object {
            if (context.mounted) AppSnackbar.error(context, 'The report could not be opened on this phone.');
          }
        } else if (email != null) {
          if (email.sent) {
            AppSnackbar.success(context, 'Report sent${email.sentTo == null ? '' : ' to ${email.sentTo}'}.');
          } else {
            AppSnackbar.error(context, email.failure ?? 'The report was not sent.');
          }
        } else if (error != null) {
          AppSnackbar.exception(context, error);
        }
      },
      builder: (context, state) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(backgroundColor: palette.surfaceMuted, foregroundColor: palette.textPrimary),
                onPressed: state.isBusy ? null : () => context.read<AttendanceReportCubit>().download(month.year, month.month),
                icon: state.action == ReportAction.downloading ? spinner(palette.textPrimary) : const Icon(Icons.download_rounded, size: 18),
                label: const Text('Download report', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton.icon(
                onPressed: state.isBusy ? null : () => context.read<AttendanceReportCubit>().email(month.year, month.month),
                icon: state.action == ReportAction.emailing ? spinner(Colors.white) : const Icon(Icons.mail_outline_rounded, size: 18),
                label: const Text('Email Report', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthStepper extends StatelessWidget {
  const _MonthStepper({required this.label, this.onPrevious, this.onNext});

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: [
            IconButton(tooltip: 'Previous month', onPressed: onPrevious, icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(
              child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            ),
            IconButton(tooltip: 'Next month', onPressed: onNext, icon: const Icon(Icons.chevron_right_rounded)),
          ],
        ),
      );
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.month});

  final AttendanceMonth month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - 1; // Monday first.
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: [
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(d, style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(context, r * 7 + c - leading + 1, daysInMonth, today)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int dayNumber, int daysInMonth, DateTime today) {
    if (dayNumber < 1 || dayNumber > daysInMonth) return const AspectRatio(aspectRatio: 1, child: SizedBox());

    final date = DateTime(month.year, month.month, dayNumber);
    final day = month.dayFor(date);
    final color = day == null ? null : attendanceColor(context, day.display);
    final isToday = date.year == today.year && date.month == today.month && date.day == today.day;

    return AspectRatio(
      aspectRatio: 1,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Semantics(
          label: '${Fmt.date(date)}${day == null ? '' : ', ${day.display.name}'}',
          button: true,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => showDayDetail(context, date: date, day: day),
            child: Container(
            decoration: BoxDecoration(
              color: color?.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: isToday ? Border.all(color: context.palette.accent, width: 1.5) : null,
            ),
            child: Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Text(
                    '$dayNumber',
                    style: TextStyle(
                      fontWeight: day == null ? FontWeight.w400 : FontWeight.w700,
                      color: color ?? context.palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = [('Present', p.success), ('Absent', p.danger), ('Half day / late', p.warning), ('Leave', p.kpiAt(1)), ('Holiday / off', p.info)];
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final (label, color) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: AppSpacing.xs),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
      ],
    );
  }
}
