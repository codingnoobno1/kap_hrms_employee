import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/di/injection.dart';
import '../../../core/models/common_models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../recruitment/domain/recruitment_models.dart';
import 'interview_card.dart';
import 'interviews_cubits.dart';

/// Interview details: the card, then when, how, where and who is on the panel.
Future<void> showInterviewDetail(BuildContext context, InterviewItem interview) => showAppSheet<void>(
      context,
      title: 'Interview Details',
      child: BlocProvider(
        create: (_) => InterviewDetailCubit(sl(), interview.id)..load(),
        child: BlocBuilder<InterviewDetailCubit, LoadState<InterviewDetail>>(
          builder: (context, state) => LoadStateView<InterviewDetail>(
            // Show the card straight away; the details fill in when they arrive.
            state: state.data == null && state.error == null
                ? LoadState(status: LoadStatus.loading, data: InterviewDetail(summary: interview))
                : state,
            onRefresh: context.read<InterviewDetailCubit>().refresh,
            builder: (context, d) => [
              InterviewCard(interview: d.summary),
              SheetSection(
                icon: Icons.event_note_outlined,
                title: 'Schedule',
                child: KeyValueCard(rows: [
                  ('Date', Fmt.date(d.summary.startsAt)),
                  ('Time', Fmt.time(d.summary.startsAt)),
                  ('Duration', d.summary.durationMinutes > 0 ? '${d.summary.durationMinutes} min' : null),
                  ('Mode', d.summary.mode),
                  ('Round', d.summary.round),
                  ('Status', d.summary.status.name),
                ]),
              ),
              if (d.location != null || d.joinUrl != null)
                SheetSection(
                  icon: Icons.place_outlined,
                  title: 'Where',
                  child: KeyValueCard(rows: [
                    if (d.location != null) ('Location', d.location),
                    if (d.joinUrl != null) ('Join link', d.joinUrl),
                  ]),
                ),
              if (d.panel.isNotEmpty)
                SheetSection(
                  icon: Icons.groups_outlined,
                  title: 'Panel',
                  child: KeyValueCard(rows: [for (final (i, name) in d.panel.indexed) ('Member ${i + 1}', name)]),
                ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
