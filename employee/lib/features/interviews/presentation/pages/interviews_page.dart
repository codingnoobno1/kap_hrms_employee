import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../manage/presentation/widgets/recruitment_sheets.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../search/presentation/search_page.dart';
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
      appBar: const BrandAppBar(actions: [SearchButton(), NotificationBell()]),
      body: BlocBuilder<InterviewsCubit, LoadState<List<InterviewItem>>>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
              child: Text(
                'Interview Schedule',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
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
                  message: 'Interviews scheduled from Shortlisted applicants appear here.',
                ),
                builder: (context, items) => [
                  for (final interview in items) ...[
                    HrInterviewCard(
                      interview: interview,
                      onTap: () => showHrInterviewDetail(context, interview),
                    ),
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
}
