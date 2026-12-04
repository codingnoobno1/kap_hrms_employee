import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../recruitment/domain/recruitment_models.dart';
import 'applicants_cubits.dart';

/// "Invite Interview": round, date and time, duration, mode and place. Returns `true` when
/// the interview was scheduled.
Future<bool?> showInviteInterview(BuildContext context, ApplicationItem application) => showAppSheet<bool>(
      context,
      title: 'Invite to Interview',
      child: BlocProvider(
        create: (_) => InviteInterviewCubit(sl()),
        child: InviteInterviewForm(application: application),
      ),
    );

class InviteInterviewForm extends StatefulWidget {
  const InviteInterviewForm({super.key, required this.application, this.now});

  final ApplicationItem application;
  final DateTime? now;

  @override
  State<InviteInterviewForm> createState() => _InviteInterviewFormState();
}

class _InviteInterviewFormState extends State<InviteInterviewForm> {
  final _round = TextEditingController(text: 'Round 1 - Screening');
  final _place = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _start = _defaultStart();
  int _duration = 60;
  String _mode = 'Online';
  bool _notify = true;

  /// Tomorrow at 10:00.
  DateTime _defaultStart() {
    final now = widget.now ?? DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 10);
  }

  @override
  void dispose() {
    _round.dispose();
    _place.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = widget.now ?? DateTime.now();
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
    context.read<InviteInterviewCubit>().send(InterviewInvite(
          applicationId: widget.application.id,
          roundCode: _round.text.trim(),
          startsAt: _start,
          durationMinutes: _duration,
          mode: _mode,
          locationOrLink: _place.text.trim().isEmpty ? null : _place.text.trim(),
          notifyCandidate: _notify,
          instructions: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<InviteInterviewCubit, InviteState>(
      listener: (context, state) {
        if (state.status == InviteStatus.sent) {
          AppSnackbar.success(context, state.message ?? 'Interview scheduled.');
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
            Text('${widget.application.candidate.displayName} · ${widget.application.jobTitle}', style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(controller: _round, label: 'Round', enabled: !busy, textInputAction: TextInputAction.next),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _PickerField(label: 'Date', value: Fmt.date(_start), icon: Icons.calendar_month_outlined, onTap: busy ? null : _pickDate),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _PickerField(label: 'Time', value: Fmt.time(_start), icon: Icons.schedule_rounded, onTap: busy ? null : _pickTime),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: _duration,
              decoration: const InputDecoration(labelText: 'Duration'),
              items: [for (final m in const [30, 45, 60, 90, 120]) DropdownMenuItem(value: m, child: Text('$m minutes'))],
              onChanged: busy ? null : (v) => setState(() => _duration = v ?? 60),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Online', label: Text('Online'), icon: Icon(Icons.videocam_outlined)),
                ButtonSegment(value: 'InPerson', label: Text('In person'), icon: Icon(Icons.place_outlined)),
              ],
              selected: {_mode},
              onSelectionChanged: busy ? null : (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _place,
              label: _mode == 'Online' ? 'Meeting link (optional)' : 'Location',
              enabled: !busy,
              keyboardType: _mode == 'Online' ? TextInputType.url : TextInputType.text,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _notes, label: 'Instructions (optional)', maxLines: 3, enabled: !busy),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notify the candidate'),
              value: _notify,
              onChanged: busy ? null : (v) => setState(() => _notify = v),
            ),
            if (state.status == InviteStatus.failure && state.message != null) ...[
              Text(state.message!, style: TextStyle(color: theme.colorScheme.error)),
              for (final e in state.errors) Text('• $e', style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppPrimaryButton(label: 'Send invite', icon: Icons.send_rounded, loading: busy, onPressed: _send),
          ],
        );
      },
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({required this.label, required this.value, required this.icon, this.onTap});

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
          child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}
