import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/hr_widgets.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../domain/recruitment_models.dart';
import '../cubit/manage_cubits.dart';
import 'shortlist_credentials_dialog.dart';

/// Interview card matching `35-hr-home.png`: blush surface, coral left stripe, status pill,
/// calendar date + alarm time + round name.
class HrInterviewCard extends StatelessWidget {
  const HrInterviewCard({super.key, required this.interview, this.onTap, this.now});

  final InterviewItem interview;
  final VoidCallback? onTap;
  final DateTime? now;

  static final _date = DateFormat('yyyy-MM-dd');

  static String pillFor(InterviewItem i, DateTime current) {
    final scheduled = i.status.isCode('Scheduled') || i.status.code.isEmpty;
    if (scheduled && i.startsAt != null && i.startsAt!.isBefore(current)) return 'Past Interview';
    return i.status.name.isEmpty ? 'Scheduled' : i.status.name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final pill = pillFor(interview, now ?? DateTime.now());
    final when = interview.startsAt;

    return Semantics(
      button: onTap != null,
      label: '${interview.candidate.displayName}, ${interview.jobTitle}, $pill',
      excludeSemantics: true,
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(border: Border(left: BorderSide(color: palette.accent, width: 3))),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        interview.candidate.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    HrStatusPill(pill, color: pill == 'Past Interview' ? palette.accent : null),
                  ],
                ),
                if (interview.jobTitle.isNotEmpty)
                  Text(interview.jobTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _MetaIcon(icon: Icons.calendar_month_outlined, text: when == null ? '—' : _date.format(when)),
                    _MetaIcon(icon: Icons.alarm_rounded, text: when == null ? '—' : DateFormat('HH:mm').format(when)),
                  ],
                ),
                if (interview.round.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(interview.round, style: theme.textTheme.labelMedium),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaIcon extends StatelessWidget {
  const _MetaIcon({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.palette.accent),
          const SizedBox(width: AppSpacing.xs),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

Future<void> showHrInterviewDetail(BuildContext context, InterviewItem interview) => showAppSheet<void>(
      context,
      title: 'Interview Details',
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
        children: [
          HrInterviewCard(interview: interview),
          SheetSection(
            icon: Icons.event_note_outlined,
            title: 'Schedule',
            child: KeyValueCard(rows: [
              ('Candidate', interview.candidate.displayName),
              ('Position', interview.jobTitle),
              ('Date', Fmt.date(interview.startsAt)),
              ('Time', Fmt.time(interview.startsAt)),
              ('Duration', interview.durationMinutes > 0 ? '${interview.durationMinutes} min' : null),
              ('Mode', interview.mode),
              ('Round', interview.round),
              ('Status', interview.status.name),
            ]),
          ),
        ],
      ),
    );

/// "View Job Details" sheet.
Future<void> showJobDetailSheet(BuildContext context, JobItem job) => showAppSheet<void>(
      context,
      title: 'View Job Details',
      child: BlocProvider(
        create: (_) => JobDetailCubit(sl(), job.id)..load(),
        child: BlocBuilder<JobDetailCubit, LoadState<JobDetail>>(
          builder: (context, state) => LoadStateView<JobDetail>(
            state: state,
            onRefresh: context.read<JobDetailCubit>().refresh,
            builder: (context, d) {
              final j = d.job;
              final palette = context.palette;
              final theme = Theme.of(context);
              return [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(j.title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            if (j.department.isNotEmpty) Text(j.department, style: theme.textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.xs),
                            Text('Posted: ${Fmt.date(d.publishedAt ?? j.updatedAt)}', style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      HrStatusPill(j.status),
                    ],
                  ),
                ),
                SheetSection(
                  icon: Icons.work_outline_rounded,
                  title: 'Job Summary',
                  child: KeyValueCard(rows: [
                    ('Location', j.location),
                    ('Job Type', [j.employmentType, j.workMode].where((s) => s.isNotEmpty).join(' · ')),
                    ('Experience', j.experience),
                    ('Salary', j.salaryRange ?? 'Not disclosed'),
                    ('Expiry Date', Fmt.date(j.expiresOn)),
                  ]),
                ),
                if (j.summary.isNotEmpty)
                  SheetSection(
                    icon: Icons.description_outlined,
                    title: 'Job Description',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        border: Border.all(color: palette.border),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(j.summary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                    ),
                  ),
                if (d.responsibilities.isNotEmpty)
                  SheetSection(
                    icon: Icons.track_changes_rounded,
                    title: 'Key Responsibilities',
                    child: _Bullets(d.responsibilities),
                  ),
                if (d.requirements.isNotEmpty)
                  SheetSection(
                    icon: Icons.school_outlined,
                    title: 'Required Qualifications',
                    child: _Bullets(d.requirements),
                  ),
                const SizedBox(height: AppSpacing.xl),
              ];
            },
          ),
        ),
      ),
    );

class _Bullets extends StatelessWidget {
  const _Bullets(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          border: Border.all(color: context.palette.border),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• $item', style: Theme.of(context).textTheme.bodyMedium),
              ),
          ],
        ),
      );
}

/// "Full Application Details" sheet matching `40-applicant-detail.png`.
/// Returns `true` if a shortlist/reject decision changed the application.
Future<bool?> showApplicantDetailSheet(BuildContext context, ApplicationItem application) => showAppSheet<bool>(
      context,
      title: 'Full Application Details',
      child: BlocProvider(
        create: (_) => ApplicantDetailCubit(sl(), application.id)..load(),
        child: _ApplicantDetailBody(fallback: application),
      ),
    );

class _ApplicantDetailBody extends StatelessWidget {
  const _ApplicantDetailBody({required this.fallback});

  final ApplicationItem fallback;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApplicantDetailCubit>();
    return BlocBuilder<ApplicantDetailCubit, LoadState<ApplicationDetail>>(
      builder: (context, state) => LoadStateView<ApplicationDetail>(
        state: state.data == null && state.error == null
            ? LoadState(status: LoadStatus.loading, data: ApplicationDetail(summary: fallback))
            : state,
        onRefresh: cubit.refresh,
        builder: (context, d) {
          final a = d.summary;
          final theme = Theme.of(context);
          final palette = context.palette;
          return [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.candidate.displayName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        Text(a.jobTitle, style: theme.textTheme.bodySmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text('Applied: ${Fmt.date(a.appliedAt)}', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  HrStatusPill(a.stage.name.isEmpty ? 'Applied' : a.stage.name),
                ],
              ),
            ),
            SheetSection(
              icon: Icons.badge_outlined,
              title: 'Personal Information',
              child: KeyValueCard(rows: [
                ('Email', a.email),
                ('Phone', a.phone),
                ('Location', d.currentLocation),
              ]),
            ),
            SheetSection(
              icon: Icons.work_outline_rounded,
              title: 'Professional Details',
              child: KeyValueCard(rows: [
                ('Applied For', a.jobTitle),
                ('Department', a.department),
                ('Experience', d.totalExperienceYears == null ? null : '${Fmt.number(d.totalExperienceYears)} years'),
                ('Notice Period', d.noticePeriodDays == null ? null : '${d.noticePeriodDays} days'),
                ('Expected CTC', d.expectedCtc == null ? null : Fmt.money(d.expectedCtc)),
                ('Rating', a.rating == null ? null : '${Fmt.number(a.rating)}/5'),
              ]),
            ),
            if (d.documents.isNotEmpty)
              SheetSection(
                icon: Icons.attach_file_rounded,
                title: 'Documents (${d.documents.length})',
                child: Column(
                  children: [
                    for (final doc in d.documents)
                      Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        decoration: BoxDecoration(
                          border: Border.all(color: palette.border),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.description_outlined, size: 18, color: palette.accent),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(doc.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(doc.categoryCode, style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (d.activity.isNotEmpty)
              SheetSection(
                icon: Icons.history_rounded,
                title: 'Timeline',
                child: KeyValueCard(rows: [
                  for (final e in d.activity.take(6))
                    (Fmt.date(e.at), [e.summary, if (e.actor != null) e.actor!].join(' · ')),
                ]),
              ),
            if (a.isUndecided) ...[
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: HrStatusColors.danger),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Reject'),
                      onPressed: () => _decide(context, cubit, ApplicationDecision.reject),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: HrStatusColors.shortlisted),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Shortlist'),
                      onPressed: () => _decide(context, cubit, ApplicationDecision.shortlist),
                    ),
                  ),
                ],
              ),
            ] else if (a.isShortlisted) ...[
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: HrStatusColors.amberAction),
                      icon: const Icon(Icons.event_available_outlined, size: 18),
                      label: const Text('Send Interview'),
                      onPressed: () async {
                        final sent = await showInviteInterviewSheet(context, a);
                        if (sent == true && context.mounted) Navigator.of(context).pop(true);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: HrStatusColors.shortlisted),
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('Accept & Send App'),
                      onPressed: () => _decide(
                        context,
                        cubit,
                        ApplicationDecision.accept,
                        customReason: 'Accepted after interview — sending Android App onboarding email',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
          ];
        },
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    ApplicantDetailCubit cubit,
    ApplicationDecision decision, {
    String? customReason,
  }) async {
    String reason = customReason ?? 'Shortlisted by HR for onboarding';
    if (decision == ApplicationDecision.reject) {
      final typed = await showDecisionReasonDialog(context, decision: decision);
      if (typed == null || !context.mounted) return;
      reason = typed;
    }

    // Show non-dismissible progress indicator while backend provisions credentials & sends ACS email.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Sending onboarding email & credentials...'),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final outcome = await cubit.decide(decision, reason);
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    if (!context.mounted) return;
    if (outcome.error != null) {
      AppSnackbar.exception(context, outcome.error!);
      return;
    }
    if (outcome.result?.credentials != null) {
      await showShortlistCredentialsDialog(context, outcome.result!.credentials!);
    } else {
      AppSnackbar.success(
        context,
        outcome.result?.message ?? (decision == ApplicationDecision.shortlist ? 'Shortlisted.' : 'Rejected.'),
      );
    }
    if (context.mounted) Navigator.of(context).pop(true);
  }
}

/// Dialog prompting for a rejection (or optional shortlist) remark.
Future<String?> showDecisionReasonDialog(
  BuildContext context, {
  required ApplicationDecision decision,
  String initial = '',
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _DecisionReasonDialog(decision: decision, initial: initial),
    );

class _DecisionReasonDialog extends StatefulWidget {
  const _DecisionReasonDialog({required this.decision, required this.initial});

  final ApplicationDecision decision;
  final String initial;

  @override
  State<_DecisionReasonDialog> createState() => _DecisionReasonDialogState();
}

class _DecisionReasonDialogState extends State<_DecisionReasonDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final requireText = widget.decision == ApplicationDecision.reject;
    return AlertDialog(
      title: Text('${widget.decision.label} applicant'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(
          labelText: requireText ? 'Reason*' : 'Remarks (optional)',
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: requireText && _controller.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _controller.text.trim()),
          child: Text(widget.decision.label),
        ),
      ],
    );
  }
}

/// "Schedule Interview" modal matching Figma (`00:20–00:23`):
/// Round, Date, Time, Mode, Meeting Link / Location, Email/SMS/CC/ICS checkboxes & Send Invite.
Future<bool?> showInviteInterviewSheet(BuildContext context, ApplicationItem application) => showAppSheet<bool>(
      context,
      title: 'Schedule Interview',
      child: BlocProvider(
        create: (_) => InviteInterviewCubit(sl()),
        child: _InviteInterviewForm(application: application),
      ),
    );

class _InviteInterviewForm extends StatefulWidget {
  const _InviteInterviewForm({required this.application});

  final ApplicationItem application;

  @override
  State<_InviteInterviewForm> createState() => _InviteInterviewFormState();
}

class _InviteInterviewFormState extends State<_InviteInterviewForm> {
  static const _roundOptions = <String>[
    'HR Screening',
    'Technical Round',
    'Manager Round',
    'Final Round',
  ];

  String _round = 'HR Screening';
  final _place = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1, 10);
  int _duration = 60;
  String _mode = 'Online';
  bool _sendEmail = true;
  bool _sendSms = false;
  bool _ccInterviewer = true;
  bool _sendCalendar = false;
  bool _confirmed = true;

  @override
  void dispose() {
    _place.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date != null) setState(() => _start = DateTime(date.year, date.month, date.day, _start.hour, _start.minute));
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_start));
    if (time != null) setState(() => _start = DateTime(_start.year, _start.month, _start.day, time.hour, time.minute));
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (!_confirmed) {
      AppSnackbar.error(context, 'Please confirm all interview details before sending the invite.');
      return;
    }
    if (_mode == 'Online' && _place.text.trim().isEmpty) {
      AppSnackbar.error(context, 'Enter a video meeting link (e.g. Google Meet / Teams / Zoom).');
      return;
    }
    context.read<InviteInterviewCubit>().send(InterviewInvite(
          applicationId: widget.application.id,
          roundCode: _round,
          startsAt: _start,
          durationMinutes: _duration,
          mode: _mode,
          locationOrLink: _place.text.trim().isEmpty ? null : _place.text.trim(),
          notifyCandidate: _sendEmail || _sendSms,
          instructions: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return BlocConsumer<InviteInterviewCubit, InviteState>(
      listener: (context, state) {
        if (state.status == InviteStatus.sent) {
          AppSnackbar.success(context, state.message ?? 'Interview invite emailed to candidate.');
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final busy = state.status == InviteStatus.submitting;
        return ListView(
          shrinkWrap: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xl),
          children: [
            Text(
              '${widget.application.candidate.displayName} · ${widget.application.jobTitle}',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Interview Details', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _round,
              decoration: const InputDecoration(labelText: 'Interview Round'),
              items: [for (final r in _roundOptions) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: busy ? null : (v) => setState(() => _round = v ?? _round),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: busy ? null : _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Interview Date', prefixIcon: Icon(Icons.calendar_month_outlined)),
                      child: Text(Fmt.date(_start)),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InkWell(
                    onTap: busy ? null : _pickTime,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Interview Time', prefixIcon: Icon(Icons.schedule_rounded)),
                      child: Text(Fmt.time(_start)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _mode,
                    decoration: const InputDecoration(labelText: 'Interview Mode'),
                    items: const [
                      DropdownMenuItem(value: 'Online', child: Text('Video Call (Online)')),
                      DropdownMenuItem(value: 'InPerson', child: Text('In-Person')),
                      DropdownMenuItem(value: 'Phone', child: Text('Phone')),
                    ],
                    onChanged: busy ? null : (v) => setState(() => _mode = v ?? 'Online'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _duration,
                    decoration: const InputDecoration(labelText: 'Duration'),
                    items: [for (final m in const [30, 45, 60, 90]) DropdownMenuItem(value: m, child: Text('$m min'))],
                    onChanged: busy ? null : (v) => setState(() => _duration = v ?? 60),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _place,
              label: _mode == 'Online' ? 'Meeting Link*' : 'Location / Store Address',
              hint: _mode == 'Online' ? 'https://meet.google.com/...' : 'Kapsons Head Office / Store',
              enabled: !busy,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _notes, label: 'Notes / Instructions (optional)', maxLines: 2, enabled: !busy),
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Send Email to Applicant'),
              value: _sendEmail,
              onChanged: busy ? null : (v) => setState(() => _sendEmail = v ?? true),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Send SMS Reminder'),
              value: _sendSms,
              onChanged: busy ? null : (v) => setState(() => _sendSms = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('CC to Interviewer'),
              value: _ccInterviewer,
              onChanged: busy ? null : (v) => setState(() => _ccInterviewer = v ?? true),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Send Calendar Invite (ICS)'),
              value: _sendCalendar,
              onChanged: busy ? null : (v) => setState(() => _sendCalendar = v ?? false),
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'I confirm all interview details are correct and the applicant will be notified.',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: _confirmed,
                onChanged: busy ? null : (v) => setState(() => _confirmed = v ?? false),
              ),
            ),
            if (state.status == InviteStatus.failure && state.message != null) ...[
              Text(state.message!, style: TextStyle(color: theme.colorScheme.error)),
              for (final e in state.errors) Text('• $e', style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppPrimaryButton(label: 'Send Invite', icon: Icons.send_rounded, loading: busy, onPressed: _send),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
