import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../../core/widgets/kpi_tile.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../manage/presentation/pages/hr_dashboard_page.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../onboarding/presentation/pages/onboarding_wizard_page.dart';
import '../../domain/home_models.dart';
import '../cubit/home_cubit.dart';
import '../cubit/work_phase_cubit.dart';
import '../widgets/identity_card.dart';
import '../widgets/interview_tile.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthBloc bloc) => bloc.state.session);
    if (session?.isCandidate ?? false) {
      return const OnboardingWizardPage();
    }
    if (session?.isHr ?? false) {
      return const HrDashboardPage();
    }
    return BlocProvider(
      create: (_) => HomeCubit(sl())..load(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  Future<void> _refresh(BuildContext context) async {
    final unread = context.read<UnreadCountCubit>();
    final phase = maybeBloc<WorkPhaseCubit>(context);
    await Future.wait([
      context.read<HomeCubit>().refresh(),
      unread.refresh(),
      if (phase != null) phase.load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isHr = context.select((AuthBloc bloc) => bloc.state.session?.isHr ?? false);
    final phase = maybeBloc<WorkPhaseCubit>(context, listen: true)?.state;
    final boarding = !isHr && (phase?.isBoarding ?? false);
    final waiting = phase != null && !phase.ready;

    if (boarding) {
      return const OnboardingWizardPage();
    }

    return Scaffold(
      appBar: const BrandAppBar(actions: [SearchButton(), NotificationBell()]),
      body: BlocBuilder<HomeCubit, LoadState<HomeData>>(
        builder: (context, state) => LoadStateView<HomeData>(
          state: state,
          onRefresh: () => _refresh(context),
          skeleton: const SkeletonDashboard(),
          // Order from the design (E05) and the MAUI Home: identity card, tiles, interview
          // schedule, then the HR & Payroll / Work & Projects / Support sections.
          builder: (context, data) => [
            if (waiting) const SkeletonDashboard(),
            if (!waiting) IdentityCardView(identity: data.summary.identity),
            if (waiting) const SizedBox.shrink() else const SizedBox(height: AppSpacing.lg),
            if (waiting)
              const SizedBox.shrink()
            else if (data.summary.kpis.isEmpty)
              const AppCard(
                child: Text('Your tiles will appear once attendance and leave are set up for you.'),
              )
            else
              KpiGrid(children: [
                for (final (index, kpi) in data.summary.kpis.indexed)
                  KpiTile(
                    label: kpi.title,
                    value: kpi.value,
                    unit: kpi.unit,
                    color: context.palette.kpiAt(index),
                    icon: iconForKpi(kpi.key),
                    unavailableReason: kpi.unavailableReason,
                    onTap: _routeForKpi(kpi.key, isHr) == null
                        ? null
                        : () => context.go(_routeForKpi(kpi.key, isHr)!),
                  ),
              ]),
            if (!waiting && (data.schedule?.isVisible ?? false)) _InterviewSchedule(schedule: data.schedule!),
            if (!waiting) ...[
              const SizedBox(height: AppSpacing.xl),
              const _ServiceSections(),
            ],
          ],
        ),
      ),
    );
  }

  static String? _routeForKpi(String key, bool isHr) {
    final k = key.toLowerCase();
    if (k.contains('leave')) return Routes.leave;
    if (k.contains('present') || k.contains('attendance') || k.contains('absent')) return Routes.attendance;
    if (isHr && k.contains('interview')) return Routes.interviews;
    return null;
  }
}

/// The scrolled part of Home in the MAUI app: three labelled pairs of service tiles.
/// My Projects and Tasks have no backend module, so they open "coming soon", as in MAUI.
class _ServiceSections extends StatelessWidget {
  const _ServiceSections();

  @override
  Widget build(BuildContext context) {
    void comingSoon(String title, String module) => showAppSheet<void>(
          context,
          title: title,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: ErrorStateView(error: FeatureNotReadyException(module)),
          ),
        );

    void info(String title, List<(String, String)> rows) => showAppSheet<void>(
          context,
          title: title,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (final (label, value) in rows) InfoRow(label: label, value: value)],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section('HR & PAYROLL', [
          _ServiceTile(
            icon: Icons.receipt_long_outlined,
            title: 'Salary Slip',
            subtitle: 'View your monthly salary details',
            onTap: () => context.push(Routes.salarySlip),
          ),
          _ServiceTile(
            icon: Icons.how_to_reg_outlined,
            title: 'Attendance',
            subtitle: 'Check your attendance records',
            onTap: () => context.go(Routes.attendance),
          ),
        ]),
        _Section('WORK & PROJECTS', [
          _ServiceTile(
            icon: Icons.work_outline_rounded,
            title: 'My Projects',
            subtitle: 'View assigned project and tasks',
            onTap: () => comingSoon('My Projects', 'Projects'),
          ),
          _ServiceTile(
            icon: Icons.task_alt_rounded,
            title: 'Tasks',
            subtitle: 'Manage your daily tasks and deadlines',
            onTap: () => comingSoon('Tasks', 'Tasks'),
          ),
        ]),
        _Section('SUPPORT', [
          _ServiceTile(
            icon: Icons.help_outline_rounded,
            title: 'Help & Support',
            subtitle: 'Get help from HR team',
            onTap: () => info('Help & Support', const [
              ('Need a hand?', 'Reach out to HR through the Kapsons helpdesk.'),
              ('Email', 'hr-support@kapsons.com'),
              ('Phone', 'Available on your employee ID card'),
            ]),
          ),
          _ServiceTile(
            icon: Icons.info_outline_rounded,
            title: 'Company Information',
            subtitle: 'Learn about KAPSONS',
            onTap: () => context.push(Routes.company),
          ),
        ]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.tiles);

  final String title;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.palette.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
              ),
            ),
            KpiGrid(children: tiles),
          ],
        ),
      );
}

/// MAUI `ServiceTile`: tinted card, outline icon, bold title, grey subtitle.
class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: AppCard(
        color: palette.card,
        borderColor: dark ? palette.border : const Color(0xFFE5E5E5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: palette.textSecondary),
            const SizedBox(height: AppSpacing.sm),
            Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.xxs),
            Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _InterviewSchedule extends StatelessWidget {
  const _InterviewSchedule({required this.schedule});

  final InterviewSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            childrenPadding: EdgeInsets.zero,
            leading: Icon(Icons.event_note_rounded, color: palette.textPrimary),
            title: Text('Interview schedule', style: Theme.of(context).textTheme.titleSmall),
            trailing: CircleAvatar(
              radius: 14,
              backgroundColor: palette.accent.withValues(alpha: 0.14),
              child: Text(
                '${schedule.interviews.length}',
                style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
            children: schedule.interviews.isEmpty
                ? [
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Text('No interviews assigned to you.'),
                    ),
                  ]
                : [
                    for (final interview in schedule.interviews) ...[
                      InterviewTile(interview: interview),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
          ),
        ),
      ),
    );
  }
}
