import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/load_cubit.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/hr_widgets.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/state_views.dart';
import '../../recruitment/domain/recruitment_models.dart';
import 'applicant_detail_sheet.dart';
import 'applicants_cubits.dart';
import 'invite_interview_sheet.dart';

/// Search box, filter chips and applicant cards (reference 06). Needs an [ApplicantsCubit]
/// and an [ApplicantQueryCubit] above it.
class ApplicantList extends StatelessWidget {
  const ApplicantList({super.key, this.title, this.showFilters = true, this.autofocus = false});

  final String? title;
  final bool showFilters;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApplicantsCubit>();
    return BlocBuilder<ApplicantQueryCubit, ApplicantQuery>(
      builder: (context, query) => BlocBuilder<ApplicantsCubit, LoadState<List<ApplicationItem>>>(
        builder: (context, state) {
          final header = <Widget>[
            if (title != null) PageTitle(title!),
            _SearchField(autofocus: autofocus),
            if (showFilters) ...[
              const SizedBox(height: AppSpacing.sm),
              const _FilterChips(),
            ],
            const SizedBox(height: AppSpacing.md),
          ];
          return LoadStateView<List<ApplicationItem>>(
            state: state,
            onRefresh: cubit.refresh,
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xxl),
            isEmpty: (items) => items.isEmpty,
            empty: Column(children: [
              ...header,
              const EmptyStateView(icon: Icons.people_outline_rounded, title: 'No applicants yet', message: 'Applications to your jobs appear here.'),
            ]),
            builder: (context, items) {
              final visible = query.apply(items);
              return [
                ...header,
                if (visible.isEmpty)
                  const EmptyStateView(icon: Icons.search_off_rounded, title: 'No matches', message: 'Try another name, or another filter.')
                else
                  for (final a in visible) ...[
                    ApplicantCard(application: a, onChanged: cubit.refresh),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ];
            },
          );
        },
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.autofocus});

  final bool autofocus;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final _controller = TextEditingController(text: context.read<ApplicantQueryCubit>().state.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        textInputAction: TextInputAction.search,
        onChanged: context.read<ApplicantQueryCubit>().setText,
        decoration: InputDecoration(
          hintText: 'Search by name or position...',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(color: context.palette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(color: context.palette.accent),
          ),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _controller.clear();
                    context.read<ApplicantQueryCubit>().setText('');
                  },
                ),
        ),
      );
}

class _FilterChips extends StatelessWidget {
  const _FilterChips();

  @override
  Widget build(BuildContext context) {
    final query = context.watch<ApplicantQueryCubit>().state;
    final palette = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Text('Filter:', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(width: AppSpacing.sm),
          for (final f in ApplicantFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                label: Text(f.label),
                selected: query.filter == f,
                showCheckmark: false,
                selectedColor: palette.accent.withValues(alpha: 0.12),
                side: BorderSide(color: query.filter == f ? palette.accent : palette.border),
                onSelected: (_) => context.read<ApplicantQueryCubit>().setFilter(f),
              ),
            ),
        ],
      ),
    );
  }
}

/// One applicant (reference 06): avatar, name, stage pill, job, applied date, rating, and
/// the View Details / Invite Interview buttons.
class ApplicantCard extends StatelessWidget {
  const ApplicantCard({super.key, required this.application, this.onChanged});

  final ApplicationItem application;

  /// Called after a decision or an invitation, so the list can reload.
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final a = application;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: palette.border),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: palette.surfaceMuted,
                child: Icon(Icons.person_outline_rounded, color: palette.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.candidate.displayName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(a.jobTitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              HrStatusPill(a.stage.name.isEmpty ? 'Applied' : a.stage.name),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Chip(icon: Icons.calendar_month_outlined, text: 'Applied ${Fmt.date(a.appliedAt)}'),
                if (a.rating != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 16, color: HrStatusColors.rating),
                      const SizedBox(width: 2),
                      Text('${Fmt.number(a.rating)}/5 Rating', style: theme.textTheme.bodySmall?.copyWith(color: palette.textPrimary)),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.only(left: 52),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _ActionButton(
                  icon: Icons.visibility_outlined,
                  label: 'View Details',
                  color: palette.accent,
                  onTap: () async {
                    await showApplicantDetail(context, a);
                    onChanged?.call();
                  },
                ),
                _ActionButton(
                  icon: Icons.call_outlined,
                  label: 'Invite Interview',
                  color: HrStatusColors.cyanAction,
                  onTap: () async {
                    final sent = await showInviteInterview(context, a);
                    if (sent == true) onChanged?.call();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(color: HrStatusColors.contactTint, borderRadius: BorderRadius.circular(4)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: context.palette.textSecondary),
            const SizedBox(width: 4),
            Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: const Color(0xFF3F3F3F)))),
          ],
        ),
      );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13))),
              ],
            ),
          ),
        ),
      );
}
