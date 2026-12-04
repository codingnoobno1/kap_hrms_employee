import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../home/presentation/widgets/interview_tile.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../domain/interviews_repository.dart';
import '../cubit/interviews_cubit.dart';

class InterviewsPage extends StatelessWidget {
  const InterviewsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => InterviewsCubit(sl())..load(),
        child: const _InterviewsView(),
      );
}

class _InterviewsView extends StatelessWidget {
  const _InterviewsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InterviewsCubit>();
    return Scaffold(
      appBar: const BrandAppBar(title: 'Interview status', actions: [SearchButton(), NotificationBell()]),
      body: BlocBuilder<InterviewsCubit, LoadState<List<InterviewItem>>>(
        builder: (context, state) => Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: const Text('My interviews'),
                    selected: cubit.mineOnly,
                    onSelected: cubit.setMineOnly,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  for (final f in InterviewFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(f.label),
                        selected: cubit.filter == f,
                        onSelected: (_) => cubit.setFilter(f),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LoadStateView<List<InterviewItem>>(
                state: state,
                onRefresh: cubit.refresh,
                isEmpty: (items) => items.isEmpty,
                empty: const EmptyStateView(
                  icon: Icons.event_note_rounded,
                  title: 'No interviews found',
                  message: 'Scheduled interviews will appear here.',
                ),
                builder: (context, items) => [
                  for (final interview in items) ...[
                    InterviewTile(interview: interview, onTap: () => _showDetail(context, interview)),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, InterviewItem interview) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(interview.candidate.displayName, style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              InfoRow(label: 'Job', value: interview.jobTitle),
              InfoRow(label: 'Round', value: interview.round),
              InfoRow(label: 'Date', value: Fmt.date(interview.startsAt)),
              InfoRow(label: 'Time', value: Fmt.time(interview.startsAt)),
              InfoRow(label: 'Duration', value: interview.durationMinutes > 0 ? '${interview.durationMinutes} min' : null),
              InfoRow(label: 'Mode', value: interview.mode),
              InfoRow(label: 'Status', value: interview.status.name),
            ],
          ),
        ),
      ),
    );
  }
}
