import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/di/injection.dart';
import '../../../core/models/common_models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/state_views.dart';
import '../../shell/hr_header.dart';
import 'interview_card.dart';
import 'interview_detail_sheet.dart';
import 'interviews_cubits.dart';

/// Interview Status tab (reference 04).
class InterviewsPage extends StatelessWidget {
  const InterviewsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => InterviewsCubit(sl())..load(),
        child: Scaffold(
          appBar: const HrHeader(),
          body: BlocBuilder<InterviewsCubit, LoadState<List<InterviewItem>>>(
            builder: (context, state) => InterviewList(
              state: state,
              onRefresh: context.read<InterviewsCubit>().refresh,
              title: 'Interview Schedule',
            ),
          ),
        ),
      );
}

/// The interview cards with their loading, empty, error and offline states. Shared with
/// the Interview Schedule tab of Notifications.
class InterviewList extends StatelessWidget {
  const InterviewList({super.key, required this.state, required this.onRefresh, this.title});

  final LoadState<List<InterviewItem>> state;
  final Future<void> Function() onRefresh;
  final String? title;

  @override
  Widget build(BuildContext context) => LoadStateView<List<InterviewItem>>(
        state: state,
        onRefresh: onRefresh,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xxl),
        isEmpty: (items) => items.isEmpty,
        empty: Column(
          children: [
            if (title != null) PageTitle(title!),
            const EmptyStateView(
              icon: Icons.event_note_outlined,
              title: 'No interviews scheduled',
              message: 'Interviews you schedule from an applicant appear here.',
            ),
          ],
        ),
        builder: (context, items) => [
          if (title != null) PageTitle(title!),
          for (final interview in items) ...[
            InterviewCard(interview: interview, onTap: () => showInterviewDetail(context, interview)),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      );
}
