import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../search/presentation/search_page.dart';
import '../../domain/recruitment_models.dart';
import '../../domain/recruitment_repository.dart';

/// "Create New Job Opportunity" screen matching references `37-create-job-top.png` and
/// `38-create-job-bottom.png`. Submitting with Status = Active publishes the opening live
/// onto `kapson.com/careers` immediately.
class CreateJobPage extends StatefulWidget {
  const CreateJobPage({super.key, this.repository});

  final RecruitmentRepository? repository;

  static Future<bool?> open(BuildContext context, {RecruitmentRepository? repository}) =>
      Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(builder: (_) => CreateJobPage(repository: repository)),
      );

  @override
  State<CreateJobPage> createState() => _CreateJobPageState();
}

class _CreateJobPageState extends State<CreateJobPage> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _experience = TextEditingController();
  final _salary = TextEditingController();
  final _description = TextEditingController();
  final _responsibilities = TextEditingController();
  final _qualifications = TextEditingController();
  final _skills = TextEditingController();

  String _department = 'Retail Operations';
  String _jobType = 'Full-time';
  String _workMode = 'On-site';
  String _status = 'Active';
  DateTime _postedDate = DateTime.now();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 30));
  bool _submitting = false;
  String? _error;

  static final _dateFmt = DateFormat('dd-MM-yyyy');

  static const _departments = <String>[
    'Retail Operations',
    'Merchandising',
    'Finance & Operations',
    'HR & Administration',
    'E-Commerce',
    'Marketing',
    'Supply Chain & Warehouse',
    'IT & Digital',
  ];

  static const _jobTypes = <String>['Full-time', 'Part-time', 'Contract', 'Internship'];
  static const _workModes = <String>['On-site', 'Hybrid', 'Remote'];
  static const _statuses = <String>['Active', 'Draft', 'Inactive'];

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _experience.dispose();
    _salary.dispose();
    _description.dispose();
    _responsibilities.dispose();
    _qualifications.dispose();
    _skills.dispose();
    super.dispose();
  }

  void _clear() {
    setState(() {
      _title.clear();
      _location.clear();
      _experience.clear();
      _salary.clear();
      _description.clear();
      _responsibilities.clear();
      _qualifications.clear();
      _skills.clear();
      _department = _departments.first;
      _jobType = _jobTypes.first;
      _workMode = _workModes.first;
      _status = 'Active';
      _postedDate = DateTime.now();
      _expiryDate = DateTime.now().add(const Duration(days: 30));
      _error = null;
    });
  }

  Future<void> _pickDate({required bool isExpiry}) async {
    final initial = isExpiry ? _expiryDate : _postedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _postedDate = picked;
        }
      });
    }
  }

  List<String> _splitLines(String text) =>
      text.split(RegExp(r'\r?\n')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  List<String> _splitCsv(String text) =>
      text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a Job Title.');
      return;
    }
    if (_location.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a Location.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final repo = widget.repository ?? sl<RecruitmentRepository>();
      final result = await repo.createJob(
        CreateJobInput(
          title: _title.text.trim(),
          department: _department,
          location: _location.text.trim(),
          employmentType: _jobType,
          workMode: _workMode,
          experience: _experience.text.trim(),
          salaryRange: _salary.text.trim(),
          summary: _description.text.trim(),
          responsibilities: _splitLines(_responsibilities.text),
          requirements: _splitLines(_qualifications.text),
          skills: _splitCsv(_skills.text),
          closesOn: _expiryDate,
          status: _status,
        ),
      );
      if (!mounted) return;
      AppSnackbar.success(
        context,
        result.message ??
            (result.isPublished
                ? 'Job created and published to the Careers page.'
                : 'Job saved as ${result.status}.'),
      );
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Could not create job right now. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    InputDecoration dec(String hint, {Widget? suffix}) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: theme.colorScheme.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            borderSide: BorderSide(color: palette.accent, width: 1.5),
          ),
          suffixIcon: suffix,
        );

    return Scaffold(
      appBar: const BrandAppBar(actions: [SearchButton(), NotificationBell()]),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    'Create New Job Opportunity',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Job Title'),
            TextField(
              key: const Key('create_job_title'),
              controller: _title,
              enabled: !_submitting,
              decoration: dec('e.g., Store Manager, Visual Merchandiser'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Department'),
            DropdownButtonFormField<String>(
              initialValue: _department,
              isExpanded: true,
              decoration: dec('Select Department'),
              items: [for (final d in _departments) DropdownMenuItem(value: d, child: Text(d))],
              onChanged: _submitting ? null : (v) => setState(() => _department = v ?? _department),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Location'),
            TextField(
              key: const Key('create_job_location'),
              controller: _location,
              enabled: !_submitting,
              decoration: dec('e.g., Chandigarh, Mohali'),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ReqLabel('Job Type'),
                      DropdownButtonFormField<String>(
                        initialValue: _jobType,
                        isExpanded: true,
                        decoration: dec('Select Job Type'),
                        items: [for (final t in _jobTypes) DropdownMenuItem(value: t, child: Text(t))],
                        onChanged: _submitting ? null : (v) => setState(() => _jobType = v ?? _jobType),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ReqLabel('Work Mode'),
                      DropdownButtonFormField<String>(
                        initialValue: _workMode,
                        isExpanded: true,
                        decoration: dec('Work Mode'),
                        items: [for (final w in _workModes) DropdownMenuItem(value: w, child: Text(w))],
                        onChanged: _submitting ? null : (v) => setState(() => _workMode = v ?? _workMode),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Experience Required (Years)'),
            TextField(
              controller: _experience,
              enabled: !_submitting,
              decoration: dec('e.g., 5-8 years'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Salary Range'),
            TextField(
              controller: _salary,
              enabled: !_submitting,
              decoration: dec('e.g., ₹8,00,000 - ₹11,00,000 p.a.'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Job Description'),
            TextField(
              controller: _description,
              enabled: !_submitting,
              maxLines: 3,
              decoration: dec('Provide detailed job description...'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Key Responsibilities'),
            TextField(
              controller: _responsibilities,
              enabled: !_submitting,
              maxLines: 3,
              decoration: dec('List key responsibilities (one per line)...'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Required Qualifications'),
            TextField(
              controller: _qualifications,
              enabled: !_submitting,
              maxLines: 3,
              decoration: dec('List required qualifications (one per line)...'),
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Required Skills (comma-separated)'),
            TextField(
              controller: _skills,
              enabled: !_submitting,
              decoration: dec('e.g., Retail Sales, Inventory Management, Visual Merchandising'),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ReqLabel('Posted Date'),
                      InkWell(
                        onTap: _submitting ? null : () => _pickDate(isExpiry: false),
                        child: InputDecorator(
                          decoration: dec('', suffix: const Icon(Icons.calendar_today_outlined, size: 18)),
                          child: Text(_dateFmt.format(_postedDate)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ReqLabel('Expiry Date'),
                      InkWell(
                        onTap: _submitting ? null : () => _pickDate(isExpiry: true),
                        child: InputDecorator(
                          decoration: dec('', suffix: const Icon(Icons.calendar_today_outlined, size: 18)),
                          child: Text(_dateFmt.format(_expiryDate)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _ReqLabel('Status'),
            DropdownButtonFormField<String>(
              initialValue: _status,
              isExpanded: true,
              decoration: dec('Status'),
              items: [for (final s in _statuses) DropdownMenuItem(value: s, child: Text(s))],
              onChanged: _submitting ? null : (v) => setState(() => _status = v ?? _status),
            ),
            if (_status == 'Active') ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Active openings are published immediately to the live Kapsons Careers page.',
                style: theme.textTheme.bodySmall?.copyWith(color: palette.success),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: palette.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(_error!, style: TextStyle(color: palette.danger)),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _submitting ? null : _clear,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                    ),
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                    ),
                    child: _submitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Submit Job', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReqLabel extends StatelessWidget {
  const _ReqLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: RichText(
        text: TextSpan(
          text: text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
          children: [
            TextSpan(
              text: '*',
              style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
