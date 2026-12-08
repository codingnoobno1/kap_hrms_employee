import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hr_widgets.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/recruitment_models.dart';
import '../cubit/manage_cubits.dart';
import '../widgets/recruitment_sheets.dart';

/// Drawer pages for Stalled Applicants and Rejected Applicants (`42-hr-drawer.png`).
class ApplicantFilterPage extends StatelessWidget {
  const ApplicantFilterPage({super.key, required this.title, this.stage});

  final String title;
  final String? stage;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ApplicationsCubit(sl(), stage: stage)..load(),
        child: Scaffold(
          appBar: AppBar(title: Text(title)),
          body: BlocBuilder<ApplicationsCubit, LoadState<List<ApplicationItem>>>(
            builder: (context, state) => LoadStateView<List<ApplicationItem>>(
              state: state,
              onRefresh: context.read<ApplicationsCubit>().refresh,
              padding: const EdgeInsets.all(AppSpacing.page),
              isEmpty: (items) => items.isEmpty,
              empty: EmptyStateView(
                icon: Icons.people_outline_rounded,
                title: 'No $title',
                message: 'Matching applications will appear here.',
              ),
              builder: (context, items) => [
                for (final a in items) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () async {
                      final changed = await showApplicantDetailSheet(context, a);
                      if (changed == true && context.mounted) {
                        context.read<ApplicationsCubit>().refresh();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        border: Border.all(color: context.palette.border),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: context.palette.card,
                            child: Text(
                              Fmt.initials(a.candidate.displayName),
                              style: TextStyle(color: context.palette.accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.candidate.displayName, style: Theme.of(context).textTheme.titleSmall),
                                Text(a.jobTitle, style: Theme.of(context).textTheme.bodySmall),
                                Text('Applied ${Fmt.date(a.appliedAt)}', style: Theme.of(context).textTheme.labelSmall),
                              ],
                            ),
                          ),
                          HrStatusPill(a.stage.name.isEmpty ? 'Applied' : a.stage.name),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
      );
}
