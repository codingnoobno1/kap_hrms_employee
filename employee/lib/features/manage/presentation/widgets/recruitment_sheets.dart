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
import '../../domain/recruitment_repository.dart';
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

/// Shared searchable Employee Master picker dialog (pulls live from `employee.Employees`).
Future<List<EmployeeMasterOption>?> _showEmployeeMasterPickerDialog(
  BuildContext context, {
  required String title,
  required List<EmployeeMasterOption> employees,
  required List<EmployeeMasterOption> initialSelected,
  bool multiSelect = true,
}) {
  return showDialog<List<EmployeeMasterOption>>(
    context: context,
    builder: (_) => _EmployeeMasterPickerDialog(
      title: title,
      employees: employees,
      initialSelected: initialSelected,
      multiSelect: multiSelect,
    ),
  );
}

class _EmployeeMasterPickerDialog extends StatefulWidget {
  const _EmployeeMasterPickerDialog({
    required this.title,
    required this.employees,
    required this.initialSelected,
    required this.multiSelect,
  });

  final String title;
  final List<EmployeeMasterOption> employees;
  final List<EmployeeMasterOption> initialSelected;
  final bool multiSelect;

  @override
  State<_EmployeeMasterPickerDialog> createState() => _EmployeeMasterPickerDialogState();
}

class _EmployeeMasterPickerDialogState extends State<_EmployeeMasterPickerDialog> {
  final _search = TextEditingController();
  late final Set<String> _selectedIds = widget.initialSelected.map((e) => e.id).toSet();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.employees
        : widget.employees
            .where((e) =>
                e.displayName.toLowerCase().contains(q) ||
                e.employeeNumber.toLowerCase().contains(q) ||
                e.jobTitle.toLowerCase().contains(q) ||
                e.department.toLowerCase().contains(q) ||
                e.email.toLowerCase().contains(q))
            .toList();

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        height: 420,
        child: Column(
          children: [
            TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search by name, code, role or dept...',
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('No employees found in Employee Master.'))
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final emp = filtered[index];
                        final checked = _selectedIds.contains(emp.id);
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: widget.multiSelect
                              ? Checkbox(
                                  value: checked,
                                  onChanged: (_) => _toggle(emp),
                                )
                              : Icon(
                                  checked ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                  color: checked ? context.palette.accent : context.palette.textSecondary,
                                ),
                          title: Text(emp.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            [emp.subtitle, if (emp.email.isNotEmpty) emp.email].where((s) => s.isNotEmpty).join('\n'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _toggle(emp),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final chosen = widget.employees.where((e) => _selectedIds.contains(e.id)).toList();
            Navigator.pop(context, chosen);
          },
          child: Text(widget.multiSelect ? 'Select (${_selectedIds.length})' : 'Select'),
        ),
      ],
    );
  }

  void _toggle(EmployeeMasterOption emp) {
    setState(() {
      if (widget.multiSelect) {
        if (_selectedIds.contains(emp.id)) {
          _selectedIds.remove(emp.id);
        } else {
          _selectedIds.add(emp.id);
        }
      } else {
        _selectedIds
          ..clear()
          ..add(emp.id);
      }
    });
  }
}

/// "Mark as Shortlist Applicant" modal matching Figma (`00:06–00:26`).
/// Moves applicant to `Shortlisted` ONLY (does NOT send Android App onboarding email yet).
Future<bool?> showShortlistApplicantSheet(
  BuildContext context,
  ApplicationItem application, {
  String initialRemark = '',
}) =>
    showAppSheet<bool>(
      context,
      title: 'Mark as Shortlist Applicant',
      child: _ShortlistApplicantForm(application: application, initialRemark: initialRemark),
    );

class _ShortlistApplicantForm extends StatefulWidget {
  const _ShortlistApplicantForm({required this.application, required this.initialRemark});

  final ApplicationItem application;
  final String initialRemark;

  @override
  State<_ShortlistApplicantForm> createState() => _ShortlistApplicantFormState();
}

class _ShortlistApplicantFormState extends State<_ShortlistApplicantForm> {
  static const _roundTypes = <String>[
    'Technical/HR Interview',
    'Online Assessment',
    'Skill Test',
    'Case Study',
    'Final Interview',
    'Other',
  ];
  static const _modes = <String>['Face to Face', 'Video Call', 'Phone Call', 'Online Portal'];
  static const _notifyMethods = <String>['Email', 'Phone Call', 'Email + Phone', 'SMS'];
  static const _priorities = <String>['High', 'Medium', 'Low'];

  final _strengths = TextEditingController();
  final _areas = TextEditingController();
  late final _phone = TextEditingController(text: widget.application.phone);
  late final _notes = TextEditingController(text: widget.initialRemark);

  String _nextRound = _roundTypes.first;
  DateTime? _expectedDate;
  TimeOfDay? _tentativeTime;
  String _mode = 'Video Call';
  String _notifyMethod = 'Email';
  bool _sendWelcome = true;
  String _priority = 'Medium';
  bool _confirmed = true;
  bool _busy = false;

  List<EmployeeMasterOption> _employees = const [];
  bool _loadingEmployees = true;
  EmployeeMasterOption? _assignedHr;
  List<EmployeeMasterOption> _panelMembers = const [];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      final list = await sl<RecruitmentRepository>().getEmployeeMaster();
      if (!mounted) return;
      setState(() {
        _employees = list;
        _loadingEmployees = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _loadingEmployees = false);
    }
  }

  @override
  void dispose() {
    _strengths.dispose();
    _areas.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expectedDate ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _expectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _tentativeTime ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null) setState(() => _tentativeTime = picked);
  }

  Future<void> _pickPanel() async {
    final chosen = await _showEmployeeMasterPickerDialog(
      context,
      title: 'Select Interviewer / Panel (Employee Master)',
      employees: _employees,
      initialSelected: _panelMembers,
      multiSelect: true,
    );
    if (chosen != null) setState(() => _panelMembers = chosen);
  }

  Future<void> _pickHrManager() async {
    final chosen = await _showEmployeeMasterPickerDialog(
      context,
      title: 'Assign To HR Manager (Employee Master)',
      employees: _employees,
      initialSelected: _assignedHr == null ? const [] : [_assignedHr!],
      multiSelect: false,
    );
    if (chosen != null && chosen.isNotEmpty) setState(() => _assignedHr = chosen.first);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_confirmed) {
      AppSnackbar.error(context, 'Please confirm the candidate is qualified for the next round.');
      return;
    }
    setState(() => _busy = true);
    DateTime? expectedUtc;
    if (_expectedDate != null) {
      final h = _tentativeTime?.hour ?? 10;
      final m = _tentativeTime?.minute ?? 0;
      expectedUtc = DateTime(_expectedDate!.year, _expectedDate!.month, _expectedDate!.day, h, m).toUtc();
    }
    final assignedHrId = _assignedHr == null ? null : int.tryParse(_assignedHr!.id);
    final summaryReason = _notes.text.trim().isNotEmpty
        ? _notes.text.trim()
        : 'Shortlisted for $_nextRound ($_mode)';
    try {
      final result = await sl<RecruitmentRepository>().decide(
        widget.application.id,
        ApplicationDecision.shortlist,
        summaryReason,
        structuredFields: {
          if (_strengths.text.trim().isNotEmpty) 'keyStrengths': _strengths.text.trim(),
          if (_areas.text.trim().isNotEmpty) 'areasToAssess': _areas.text.trim(),
          'nextRoundType': _nextRound,
          if (expectedUtc != null) 'expectedInterviewUtc': expectedUtc.toIso8601String(),
          'interviewMode': _mode,
          'notificationMethod': _notifyMethod,
          if (assignedHrId != null) 'assignedHrEmployeeId': assignedHrId,
          'priorityLevel': _priority,
          if (_notes.text.trim().isNotEmpty) 'internalRemarks': _notes.text.trim(),
        },
      );
      if (!mounted) return;
      AppSnackbar.success(
        context,
        result.message ?? '${widget.application.candidate.displayName} shortlisted. Next: tap Invite Interview.',
      );
      Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppSnackbar.error(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xl),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7EE),
            border: Border.all(color: const Color(0xFF9AD9B0)),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Shortlist Approval', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1A7F37))),
              SizedBox(height: 2),
              Text(
                'Mark applicant as shortlisted. They will be invited for the next round of selection.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF1F6E38)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _strengths,
          label: 'Key Strengths',
          hint: 'List top 2-3 strengths of the candidate...',
          maxLines: 2,
          enabled: !_busy,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _areas,
          label: 'Areas to Assess Further',
          hint: 'What should we focus on in next round?',
          maxLines: 2,
          enabled: !_busy,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Next Round Details', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: _nextRound,
          decoration: const InputDecoration(labelText: 'Next Round Type'),
          items: [for (final r in _roundTypes) DropdownMenuItem(value: r, child: Text(r))],
          onChanged: _busy ? null : (v) => setState(() => _nextRound = v ?? _nextRound),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _busy ? null : _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expected Interview Date',
                    suffixIcon: Icon(Icons.calendar_month_outlined, size: 18),
                  ),
                  child: Text(_expectedDate == null ? 'dd-mm-yyyy' : DateFormat('dd-MM-yyyy').format(_expectedDate!)),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: InkWell(
                onTap: _busy ? null : _pickTime,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tentative Interview Time',
                    suffixIcon: Icon(Icons.schedule_rounded, size: 18),
                  ),
                  child: Text(_tentativeTime == null ? '--:--' : _tentativeTime!.format(context)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          initialValue: _mode,
          decoration: const InputDecoration(labelText: 'Interview Mode'),
          items: [for (final m in _modes) DropdownMenuItem(value: m, child: Text(m))],
          onChanged: _busy ? null : (v) => setState(() => _mode = v ?? _mode),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Notification Settings', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: _notifyMethod,
          decoration: const InputDecoration(labelText: 'Notification Method'),
          items: [for (final m in _notifyMethods) DropdownMenuItem(value: m, child: Text(m))],
          onChanged: _busy ? null : (v) => setState(() => _notifyMethod = v ?? _notifyMethod),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _phone,
          label: 'Phone Number (if applicable)',
          hint: '10-digit phone number',
          enabled: !_busy,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Send welcome message with details'),
          value: _sendWelcome,
          onChanged: _busy ? null : (v) => setState(() => _sendWelcome = v ?? true),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('HR Assignment (Employee Master)', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: (_busy || _loadingEmployees) ? null : _pickHrManager,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Assigned To (HR Manager)',
              suffixIcon: _loadingEmployees
                  ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                  : const Icon(Icons.arrow_drop_down_rounded),
            ),
            child: Text(
              _assignedHr == null
                  ? (_loadingEmployees ? 'Loading Employee Master...' : 'Select HR Manager from Employee Master')
                  : '${_assignedHr!.displayName} (${_assignedHr!.employeeNumber})',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          initialValue: _priority,
          decoration: const InputDecoration(labelText: 'Priority Level'),
          items: [for (final p in _priorities) DropdownMenuItem(value: p, child: Text(p))],
          onChanged: _busy ? null : (v) => setState(() => _priority = v ?? _priority),
        ),
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: (_busy || _loadingEmployees) ? null : _pickPanel,
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Interviewer / Evaluator Panel (Employee Master)',
              suffixIcon: Icon(Icons.groups_outlined),
            ),
            child: _panelMembers.isEmpty
                ? Text(_loadingEmployees ? 'Loading Employee Master...' : 'Select panel from Employee Master')
                : Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final emp in _panelMembers)
                        Chip(
                          label: Text(emp.displayName, style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                          onDeleted: _busy
                              ? null
                              : () => setState(() => _panelMembers = _panelMembers.where((x) => x.id != emp.id).toList()),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _notes,
          label: 'Additional Notes',
          hint: 'Any team comments or notes...',
          maxLines: 2,
          enabled: !_busy,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'I confirm the candidate is qualified for the next round and details are accurate.',
            style: TextStyle(fontSize: 12.5),
          ),
          value: _confirmed,
          onChanged: _busy ? null : (v) => setState(() => _confirmed = v ?? false),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: HrStatusColors.shortlisted,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Mark as Shortlist Applicant', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

/// "Schedule Interview" modal matching Figma (`00:36–00:44`):
/// Evaluation & Assessment, Interview Details, Employee Master Interviewing Panel Picker
/// (auto-filling Interviewer Email & Phone), Invitation Message, HR Assignment, and Checkboxes.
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
  static const _ratingOptions = <String>['Select Rating', '5 - Excellent', '4 - Strong', '3 - Good', '2 - Fair'];
  static const _reasonOptions = <String>['Select Reason', 'Strong Skills Match', 'Relevant Retail Experience', 'Culture Fit', 'Referral'];
  static const _modeOptions = <String>['Video Call', 'Face to Face', 'Phone Call', 'Online Portal'];
  static const _priorityOptions = <String>['High', 'Medium', 'Low'];

  String _rating = 'Select Rating';
  String _shortlistReason = 'Select Reason';
  final _feedback = TextEditingController();
  final _strengths = TextEditingController();
  final _areas = TextEditingController();

  String _round = 'HR Screening';
  late DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1, 10);
  int _duration = 60;
  String _modeLabel = 'Video Call';
  final _place = TextEditingController();
  final _interviewerEmail = TextEditingController();
  final _interviewerPhone = TextEditingController();
  late final _invitationMsg = TextEditingController(
    text:
        'Please confirm your availability. In case of any conflict, please let us know at least 24 hours in advance.\n\nBest regards,\nKapsons HR Team',
  );
  String _priority = 'Medium';
  final _internalComments = TextEditingController();
  final _notes = TextEditingController();

  bool _sendEmail = true;
  bool _sendSms = false;
  bool _ccInterviewer = true;
  bool _sendCalendar = false;
  bool _confirmed = true;

  List<EmployeeMasterOption> _employees = const [];
  bool _loadingEmployees = true;
  List<EmployeeMasterOption> _panelMembers = const [];
  EmployeeMasterOption? _assignedHr;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      final list = await sl<RecruitmentRepository>().getEmployeeMaster();
      if (!mounted) return;
      setState(() {
        _employees = list;
        _loadingEmployees = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _loadingEmployees = false);
    }
  }

  @override
  void dispose() {
    _feedback.dispose();
    _strengths.dispose();
    _areas.dispose();
    _place.dispose();
    _interviewerEmail.dispose();
    _interviewerPhone.dispose();
    _invitationMsg.dispose();
    _internalComments.dispose();
    _notes.dispose();
    super.dispose();
  }

  String get _apiMode => switch (_modeLabel) {
        'Face to Face' => 'InPerson',
        'Phone Call' => 'Phone',
        _ => 'Online',
      };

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

  Future<void> _pickPanel() async {
    final chosen = await _showEmployeeMasterPickerDialog(
      context,
      title: 'Interview By / HOD (Employee Master)',
      employees: _employees,
      initialSelected: _panelMembers,
      multiSelect: true,
    );
    if (chosen != null) {
      setState(() {
        _panelMembers = chosen;
        final emails = chosen.map((e) => e.email).where((s) => s.isNotEmpty).join(', ');
        final phones = chosen.map((e) => e.phone).where((s) => s.isNotEmpty).join(', ');
        _interviewerEmail.text = emails;
        _interviewerPhone.text = phones;
      });
    }
  }

  Future<void> _pickHrManager() async {
    final chosen = await _showEmployeeMasterPickerDialog(
      context,
      title: 'Assigned To (HR Manager)',
      employees: _employees,
      initialSelected: _assignedHr == null ? const [] : [_assignedHr!],
      multiSelect: false,
    );
    if (chosen != null && chosen.isNotEmpty) setState(() => _assignedHr = chosen.first);
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (!_confirmed) {
      AppSnackbar.error(context, 'Please confirm all interview details before sending the invite.');
      return;
    }
    if (_panelMembers.isEmpty) {
      AppSnackbar.error(context, 'Please select at least one Interviewer / HOD from Employee Master.');
      return;
    }
    if (_apiMode == 'Online' && _place.text.trim().isEmpty) {
      AppSnackbar.error(context, 'Enter a video meeting link (e.g. Google Meet / Teams / Zoom).');
      return;
    }

    final instructionParts = <String>[
      if (_invitationMsg.text.trim().isNotEmpty) _invitationMsg.text.trim(),
      'Interview Panel: ${_panelMembers.map((e) => '${e.displayName} (${e.employeeNumber})').join(', ')}',
      if (_notes.text.trim().isNotEmpty) 'Notes: ${_notes.text.trim()}',
    ];

    context.read<InviteInterviewCubit>().send(InterviewInvite(
          applicationId: widget.application.id,
          roundCode: _round,
          startsAt: _start,
          durationMinutes: _duration,
          mode: _apiMode,
          locationOrLink: _place.text.trim().isEmpty ? null : _place.text.trim(),
          notifyCandidate: _sendEmail || _sendSms,
          ccInterviewers: _ccInterviewer,
          panelMemberIds: _panelMembers.map((e) => e.id).toList(),
          instructions: instructionParts.join('\n\n'),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return BlocConsumer<InviteInterviewCubit, InviteState>(
      listener: (context, state) {
        if (state.status == InviteStatus.sent) {
          AppSnackbar.success(context, state.message ?? 'Interview invite emailed to candidate & panel.');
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
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Applicant Email', isDense: true),
              child: Text(widget.application.email.isEmpty ? '—' : widget.application.email),
            ),
            const SizedBox(height: AppSpacing.sm),
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Applied Position', isDense: true),
              child: Text(widget.application.jobTitle.isEmpty ? '—' : widget.application.jobTitle),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Evaluation & Assessment', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _rating,
              decoration: const InputDecoration(labelText: 'Overall Rating'),
              items: [for (final r in _ratingOptions) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: busy ? null : (v) => setState(() => _rating = v ?? _rating),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _shortlistReason,
              decoration: const InputDecoration(labelText: 'Shortlist Reason'),
              items: [for (final r in _reasonOptions) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: busy ? null : (v) => setState(() => _shortlistReason = v ?? _shortlistReason),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _feedback, label: 'Assessment Feedback', hint: 'Detailed reasons for shortlisting...', maxLines: 2, enabled: !busy),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _strengths, label: 'Key Strengths', hint: 'List top 2-3 strengths of the candidate...', maxLines: 2, enabled: !busy),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _areas, label: 'Areas to Assess Further', hint: 'What should we focus on in next round?', maxLines: 2, enabled: !busy),
            const SizedBox(height: AppSpacing.md),
            Text('Interview Details', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _round,
              decoration: const InputDecoration(labelText: 'Interview Round'),
              items: [for (final r in _roundOptions) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: busy ? null : (v) => setState(() => _round = v ?? _round),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: busy ? null : _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Interview Date', suffixIcon: Icon(Icons.calendar_month_outlined, size: 18)),
                      child: Text(DateFormat('dd-MM-yyyy').format(_start)),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: InkWell(
                    onTap: busy ? null : _pickTime,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Interview Time', suffixIcon: Icon(Icons.schedule_rounded, size: 18)),
                      child: Text(Fmt.time(_start)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _modeLabel,
                    decoration: const InputDecoration(labelText: 'Interview Mode'),
                    items: [for (final m in _modeOptions) DropdownMenuItem(value: m, child: Text(m))],
                    onChanged: busy ? null : (v) => setState(() => _modeLabel = v ?? _modeLabel),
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
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _place,
              label: _apiMode == 'Online' ? 'Location / Meeting Link*' : 'Address / Meeting Details',
              hint: _apiMode == 'Online' ? 'https://meet.google.com/...' : 'Office address, video call link, or meeting details',
              enabled: !busy,
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: (busy || _loadingEmployees) ? null : _pickPanel,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Interview By / HOD* (Employee Master)',
                  suffixIcon: _loadingEmployees
                      ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                      : const Icon(Icons.groups_outlined),
                ),
                child: _panelMembers.isEmpty
                    ? Text(
                        _loadingEmployees ? 'Loading Employee Master...' : 'Tap to select Interviewing Panel from Employee Master',
                        style: TextStyle(color: palette.textSecondary),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final emp in _panelMembers)
                            Chip(
                              label: Text('${emp.displayName} (${emp.employeeNumber})', style: const TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact,
                              onDeleted: busy
                                  ? null
                                  : () {
                                      final updated = _panelMembers.where((x) => x.id != emp.id).toList();
                                      setState(() {
                                        _panelMembers = updated;
                                        _interviewerEmail.text = updated.map((e) => e.email).where((s) => s.isNotEmpty).join(', ');
                                        _interviewerPhone.text = updated.map((e) => e.phone).where((s) => s.isNotEmpty).join(', ');
                                      });
                                    },
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _interviewerEmail,
              label: 'Interviewer Email (auto-filled from Employee Master)',
              hint: 'Auto-populated when panelist is selected',
              enabled: !busy,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _interviewerPhone,
              label: 'Interviewer Phone (auto-filled from Employee Master)',
              hint: 'Auto-populated when panelist is selected',
              enabled: !busy,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              controller: _invitationMsg,
              label: 'Invitation Message',
              maxLines: 4,
              enabled: !busy,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('HR Assignment', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.sm),
            InkWell(
              onTap: (busy || _loadingEmployees) ? null : _pickHrManager,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Assigned To (HR Manager)',
                  suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                ),
                child: Text(
                  _assignedHr == null
                      ? 'Select HR Manager from Employee Master'
                      : '${_assignedHr!.displayName} (${_assignedHr!.employeeNumber})',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Priority Level'),
              items: [for (final p in _priorityOptions) DropdownMenuItem(value: p, child: Text(p))],
              onChanged: busy ? null : (v) => setState(() => _priority = v ?? _priority),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _internalComments, label: 'Internal Comments', hint: 'Any team comments or notes...', maxLines: 2, enabled: !busy),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _notes, label: 'Notes', hint: 'Additional venue / preparation notes...', maxLines: 2, enabled: !busy),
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
                  'I confirm all interview details are correct and ready to send.',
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
