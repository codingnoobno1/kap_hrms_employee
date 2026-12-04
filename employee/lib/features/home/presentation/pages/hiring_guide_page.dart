import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../menu/domain/self_service_models.dart';
import '../cubit/work_phase_cubit.dart';

/// One screen in the hiring welcome guide. Nothing here is submitted.
class HiringGuideStep {
  const HiringGuideStep({
    required this.kicker,
    required this.title,
    required this.body,
    required this.points,
    this.includeTask,
  });

  final String kicker;
  final String title;
  final String body;
  final List<String> points;

  /// Checklist rows that belong on this screen, when the person already has a plan.
  final bool Function(OnboardingTask task)? includeTask;

  List<OnboardingTask> tasksFor(Onboarding onboarding) {
    final match = includeTask;
    if (match == null) return const [];
    return onboarding.tasks.where(match).toList();
  }
}

bool _titleHas(OnboardingTask task, String word) => task.title.toLowerCase().contains(word);

/// The hiring walk, in the order a joiner meets it. Forms stay on the page HR sent.
final List<HiringGuideStep> hiringGuideSteps = [
  const HiringGuideStep(
    kicker: 'Welcome',
    title: 'You are joining Kapsons',
    body: 'This phone is your guide until HR marks you hired. Fill the forms and upload the documents on the joining page HR sent you.',
    points: [
      'Home shows what is waiting on you, and what is with HR.',
      'Attendance, leave and pay stay closed while you are joining.',
      'When HR marks you hired, this phone opens your work home.',
    ],
  ),
  const HiringGuideStep(
    kicker: 'How joining works',
    title: 'Two sides of the same checklist',
    body: 'You prepare your details. HR checks them and places you. The bar along the bottom switches between those two lists.',
    points: [
      'Yours: the forms and the scans only you can provide.',
      'With HR: verification, your placement, and anything they issue you.',
      'A finished-looking list still waits until HR marks the application hired.',
    ],
  ),
  HiringGuideStep(
    kicker: 'Your forms',
    title: 'Personal, family and statutory details',
    body: 'Confirm who you are, in the same words as your identity documents.',
    points: const [
      'Legal name, date of birth, gender and marital status.',
      'Blood group, religion, nationality and family details.',
      'PAN and Aadhaar numbers, matching the cards you will upload.',
    ],
    includeTask: (task) => _titleHas(task, 'personal'),
  ),
  HiringGuideStep(
    kicker: 'Your forms',
    title: 'Address and emergency contact',
    body: 'HR needs a place to reach you, and one person to call if they cannot.',
    points: const [
      'Permanent address and current address.',
      'City, state, country and pincode for each.',
      'One emergency contact: name, relationship and phone.',
    ],
    includeTask: (task) => _titleHas(task, 'address') || _titleHas(task, 'emergency'),
  ),
  HiringGuideStep(
    kicker: 'Your forms',
    title: 'Bank account, PF and ESI',
    body: 'Salary is paid to this account after you are hired. Share PF or ESI only if you already have them.',
    points: const [
      'Account holder, bank, account number, IFSC and branch.',
      'Account type, such as savings.',
      'Existing UAN, PF or ESI numbers, if they apply to you.',
    ],
    includeTask: (task) => _titleHas(task, 'bank') || _titleHas(task, 'pf'),
  ),
  HiringGuideStep(
    kicker: 'Your forms',
    title: 'Education and previous employment',
    body: 'These two are optional. Add them when they apply. Skip them when they do not.',
    points: const [
      'Highest qualification, specialisation, institute and passing year.',
      'Board or university, and CGPA or percentage.',
      'Previous company, designation, tenure, last pay and reason for leaving.',
    ],
    includeTask: (task) =>
        (_titleHas(task, 'education') && !_titleHas(task, 'certificate')) || _titleHas(task, 'previous'),
  ),
  HiringGuideStep(
    kicker: 'Your documents',
    title: 'What to upload',
    body: 'Use a clear scan or photograph. The name on each file should match the form you just filled.',
    points: const [
      'PAN card and Aadhaar card.',
      'Highest qualification certificate and mark sheet.',
      'The offer letter with your signature.',
      'Relieving or experience letters, if you have prior employment.',
    ],
    includeTask: (task) =>
        _titleHas(task, 'pan') ||
        _titleHas(task, 'aadhaar') ||
        _titleHas(task, 'certificate') ||
        _titleHas(task, 'letter') ||
        _titleHas(task, 'offer'),
  ),
  HiringGuideStep(
    kicker: 'With HR',
    title: 'What HR finishes',
    body: 'You wait on this part. HR records the outcome, then marks you hired.',
    points: const [
      'Background verification.',
      'Your division, designation and reporting manager.',
      'A laptop, ID badge or store equipment, if one is issued to you.',
    ],
    includeTask: (task) => !task.isMine,
  ),
  const HiringGuideStep(
    kicker: 'After hiring',
    title: 'When HR marks you hired',
    body: 'Hired is the last stage. The phone then sets you as onboarded and opens the work home.',
    points: [
      'Your joining checklist closes.',
      'Attendance, leave, salary and gate pass open on this phone.',
      'Until that decision, stay on the joining home.',
    ],
  ),
];

/// Welcome and guidance for someone HR has not yet marked hired.
class HiringGuidePage extends StatefulWidget {
  const HiringGuidePage({super.key, this.onboarding});

  /// When omitted, the signed-in checklist is read from [WorkPhaseCubit].
  final Onboarding? onboarding;

  @override
  State<HiringGuidePage> createState() => _HiringGuidePageState();
}

class _HiringGuidePageState extends State<HiringGuidePage> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int next) {
    _controller.animateToPage(next, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = widget.onboarding ??
        maybeBloc<WorkPhaseCubit>(context, listen: true)?.state.onboarding ??
        const Onboarding();
    final last = _index == hiringGuideSteps.length - 1;
    final palette = context.palette;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hiring guide'),
        leading: IconButton(onPressed: _close, icon: const Icon(Icons.close_rounded)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: (_index + 1) / hiringGuideSteps.length,
                    minHeight: 6,
                    backgroundColor: palette.surfaceMuted,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${_index + 1} of ${hiringGuideSteps.length}',
                  style: theme.textTheme.labelSmall?.copyWith(color: palette.accent, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: hiringGuideSteps.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => _GuideBody(step: hiringGuideSteps[index], onboarding: onboarding),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.lg),
            child: Row(
              children: [
                if (_index > 0) ...[
                  Expanded(child: AppSecondaryButton(label: 'Back', onPressed: () => _go(_index - 1))),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: AppPrimaryButton(
                    label: last ? 'Go to checklist' : 'Next',
                    onPressed: last ? _close : () => _go(_index + 1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideBody extends StatelessWidget {
  const _GuideBody({required this.step, required this.onboarding});

  final HiringGuideStep step;
  final Onboarding onboarding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final tasks = step.tasksFor(onboarding);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.lg),
      children: [
        Text(
          step.kicker.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(color: palette.accent, fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(step.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.2)),
        const SizedBox(height: AppSpacing.md),
        Text(step.body, style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary, height: 1.4)),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < step.points.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: palette.accent.withValues(alpha: 0.12), shape: BoxShape.circle),
                      child: Text('${i + 1}', style: theme.textTheme.labelSmall?.copyWith(color: palette.accent, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(step.points[i], style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (tasks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('ON YOUR CHECKLIST', style: theme.textTheme.labelMedium?.copyWith(color: palette.textSecondary, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
          const SizedBox(height: AppSpacing.sm),
          for (final task in tasks) ...[
            AppCard(
              child: Row(
                children: [
                  Expanded(child: Text(task.title, style: theme.textTheme.titleSmall)),
                  if (task.status.isNotEmpty) StatusChip(label: task.status, tone: task.tone),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}
