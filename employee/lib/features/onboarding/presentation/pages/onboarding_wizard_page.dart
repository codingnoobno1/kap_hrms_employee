import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../search/presentation/search_page.dart';
import '../../domain/onboarding_wizard_models.dart';
import '../cubit/onboarding_wizard_cubit.dart';

/// 9-step Employee Onboarding Wizard matching references `43` through `51`:
/// Personal · Employment · Education · Experience · Bank · Emergency · Edu Docs · Docs · Agreement.
class OnboardingWizardPage extends StatelessWidget {
  const OnboardingWizardPage({super.key, this.standalone = false});

  /// True when pushed over the shell (e.g. from Menu -> Employee Onboarding);
  /// false when rendered directly as the Candidate Home screen.
  final bool standalone;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => OnboardingWizardCubit(sl())..load(),
        child: _OnboardingWizardView(standalone: standalone),
      );
}

class _EducationEntry {
  _EducationEntry({
    this.qualification = 'Select Qualification',
    String institute = '',
    String course = '',
    String passingYear = '',
    String score = '',
  })  : institute = TextEditingController(text: institute),
        course = TextEditingController(text: course),
        passingYear = TextEditingController(text: passingYear),
        score = TextEditingController(text: score);

  String qualification;
  final TextEditingController institute;
  final TextEditingController course;
  final TextEditingController passingYear;
  final TextEditingController score;

  void dispose() {
    institute.dispose();
    course.dispose();
    passingYear.dispose();
    score.dispose();
  }
}

class _OnboardingWizardView extends StatefulWidget {
  const _OnboardingWizardView({required this.standalone});

  final bool standalone;

  @override
  State<_OnboardingWizardView> createState() => _OnboardingWizardViewState();
}

class _OnboardingWizardViewState extends State<_OnboardingWizardView> {
  static const _stepTabs = <String>[
    'Personal',
    'Employment',
    'Education',
    'Experience',
    'Bank',
    'Emergency',
    'Edu Docs',
    'Docs',
    'Agreement',
  ];

  static const _stepTitles = <String>[
    'Personal Info',
    'Employment',
    'Education',
    'Experience',
    'Bank Details',
    'Emergency Contact',
    'Edu Docs',
    'Documents',
    'Agreements',
  ];

  static const _departmentOptions = <String>[
    'Select Department',
    'Retail Operations',
    'Digital Commerce',
    'Human Resources',
    'Finance & Operations',
    'Brand Experience',
    'Merchandising',
    'Warehouse & Logistics',
    'IT & Systems',
    'Administration',
  ];

  static const _locationOptions = <String>[
    'Select Location',
    'Head Office - Chandigarh',
    'Chandigarh',
    'Mohali',
    'Ludhiana',
    'Jalandhar',
    'Amritsar',
    'Delhi NCR',
    'Gurugram',
    'Regional Office',
  ];

  static final _dateFmt = DateFormat('dd/MM/yyyy');

  bool _hydrated = false;

  // Step 1: Personal
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _dob = TextEditingController();
  String _gender = 'Select';
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _zipCode = TextEditingController();
  final _country = TextEditingController(text: 'India');
  final _aadhaarNumber = TextEditingController();
  final _panNumber = TextEditingController();
  final _uanNumber = TextEditingController();

  // Step 2: Employment
  final _designation = TextEditingController();
  String _department = 'Select Department';
  final _joiningDate = TextEditingController();
  String _officeLocation = 'Select Location';
  final _reportingManager = TextEditingController();
  final _annualSalary = TextEditingController();

  // Step 3: Education
  final List<_EducationEntry> _educations = [_EducationEntry()];

  // Step 4: Experience
  final _totalExperience = TextEditingController();
  final _previousCompanies = TextEditingController();
  final _keySkills = TextEditingController();

  // Step 5: Bank
  final _bankName = TextEditingController();
  final _accountNumber = TextEditingController();
  final _ifscCode = TextEditingController();
  final _accountHolder = TextEditingController();
  String _accountType = 'Select Type';

  // Step 6: Emergency
  final _emergencyName = TextEditingController();
  final _emergencyRelation = TextEditingController();
  final _emergencyPhone = TextEditingController();
  final _emergencyAddress = TextEditingController();

  // Step 9: Agreements
  bool _agreeTerms = false;
  bool _agreeConfidentiality = false;
  bool _agreeBgCheck = false;
  bool _agreeAuthorized = false;
  bool _agreeAccurate = false;

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _lastName,
      _email,
      _phone,
      _dob,
      _address,
      _city,
      _state,
      _zipCode,
      _country,
      _aadhaarNumber,
      _panNumber,
      _uanNumber,
      _designation,
      _joiningDate,
      _reportingManager,
      _annualSalary,
      _totalExperience,
      _previousCompanies,
      _keySkills,
      _bankName,
      _accountNumber,
      _ifscCode,
      _accountHolder,
      _emergencyName,
      _emergencyRelation,
      _emergencyPhone,
      _emergencyAddress,
    ]) {
      c.dispose();
    }
    for (final e in _educations) {
      e.dispose();
    }
    super.dispose();
  }

  void _hydrateFromServer(CandidateOnboardingData data) {
    if (_hydrated) return;
    _hydrated = true;

    final p = data.valuesFor('PERSONAL_DETAILS');
    final nameParts = data.candidateName.trim().split(RegExp(r'\s+'));
    _firstName.text = p['firstName'] ?? (nameParts.isNotEmpty ? nameParts.first : '');
    _lastName.text = p['lastName'] ?? (nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '');
    _email.text = p['email'] ?? data.email;
    _phone.text = p['phone'] ?? '';
    _dob.text = p['dob'] ?? '';
    if ((p['gender'] ?? '').isNotEmpty) _gender = p['gender']!;
    _address.text = p['address'] ?? '';
    _city.text = p['city'] ?? '';
    _state.text = p['state'] ?? '';
    _zipCode.text = p['zipCode'] ?? '';
    if ((p['country'] ?? '').isNotEmpty) _country.text = p['country']!;
    _aadhaarNumber.text = p['aadhaarNumber'] ?? '';
    _panNumber.text = p['panNumber'] ?? '';
    _uanNumber.text = p['uanNumber'] ?? '';

    _designation.text = p['designation'] ?? data.jobTitle;
    final rawDept = (p['department'] ?? '').trim();
    _department = _departmentOptions.contains(rawDept) ? rawDept : 'Select Department';
    _joiningDate.text = p['joiningDate'] ?? (data.joiningOn != null ? _dateFmt.format(data.joiningOn!) : '');
    final rawLoc = (p['officeLocation'] ?? '').trim();
    _officeLocation = _locationOptions.contains(rawLoc) ? rawLoc : 'Select Location';
    _reportingManager.text = p['reportingManager'] ?? '';
    _annualSalary.text = p['annualSalary'] ?? '';

    final edu = data.valuesFor('EDUCATION_HISTORY');
    final eduJson = edu['educationJson'];
    if (eduJson != null && eduJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(eduJson);
        if (decoded is List && decoded.isNotEmpty) {
          for (final e in _educations) {
            e.dispose();
          }
          _educations
            ..clear()
            ..addAll(decoded.whereType<Map<String, dynamic>>().map(
                  (m) => _EducationEntry(
                    qualification: (m['qualification'] as String?) ?? "Bachelor's Degree",
                    institute: (m['institute'] as String?) ?? '',
                    course: (m['course'] as String?) ?? '',
                    passingYear: (m['passingYear'] as String?) ?? '',
                    score: (m['score'] as String?) ?? '',
                  ),
                ));
        }
      } on Object {
        // Keep default single blank entry.
      }
    }

    final exp = data.valuesFor('PREVIOUS_EMPLOYMENT');
    _totalExperience.text = exp['totalExperience'] ?? '';
    _previousCompanies.text = exp['previousCompanies'] ?? '';
    _keySkills.text = exp['keySkills'] ?? '';

    final bank = data.valuesFor('BANK_ACCOUNT');
    _bankName.text = bank['bankName'] ?? '';
    _accountNumber.text = bank['accountNumber'] ?? '';
    _ifscCode.text = bank['ifscCode'] ?? '';
    _accountHolder.text = bank['accountHolder'] ?? data.candidateName;
    if ((bank['accountType'] ?? '').isNotEmpty) _accountType = bank['accountType']!;

    final emg = data.valuesFor('ADDRESS_EMERGENCY');
    _emergencyName.text = emg['contactName'] ?? '';
    _emergencyRelation.text = emg['relationship'] ?? '';
    _emergencyPhone.text = emg['phone'] ?? '';
    _emergencyAddress.text = emg['address'] ?? '';

    _agreeTerms = p['agreement_terms'] == 'true';
    _agreeConfidentiality = p['agreement_confidentiality'] == 'true';
    _agreeBgCheck = p['agreement_bgCheck'] == 'true';
    _agreeAuthorized = p['agreement_authorized'] == 'true';
    _agreeAccurate = p['agreement_accurate'] == 'true';
  }

  Future<void> _pickDateInto(TextEditingController controller, {DateTime? initial}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(1998, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => controller.text = _dateFmt.format(picked));
    }
  }

  Future<void> _pickAndUpload(OnboardingWizardCubit cubit, OnboardingDocSlot slot, int stepIndex) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.first;
      final bytes = picked.bytes ?? (picked.path != null ? await File(picked.path!).readAsBytes() : null);
      if (bytes == null || bytes.isEmpty) {
        if (mounted) AppSnackbar.error(context, 'Could not read the selected file.');
        return;
      }
      final err = await cubit.uploadDocument(
        categoryCode: slot.categoryCode,
        fileName: picked.name,
        bytes: bytes,
        stepIndex: stepIndex,
      );
      if (!mounted) return;
      if (err == null) {
        AppSnackbar.success(context, '${slot.label} uploaded (${picked.name}).');
      } else {
        AppSnackbar.error(context, err);
      }
    } on Object {
      if (mounted) AppSnackbar.error(context, 'Could not open file picker.');
    }
  }

  Future<void> _handleNext(OnboardingWizardCubit cubit, int step) async {
    FocusScope.of(context).unfocus();
    String? err;

    switch (step) {
      case 0:
        if (_firstName.text.trim().isEmpty || _email.text.trim().isEmpty) {
          AppSnackbar.error(context, 'Enter your First Name and Email to continue.');
          return;
        }
        err = await cubit.saveFormTask(
          stepIndex: 0,
          taskCode: 'PERSONAL_DETAILS',
          values: {
            'firstName': _firstName.text.trim(),
            'lastName': _lastName.text.trim(),
            'email': _email.text.trim(),
            'phone': _phone.text.trim(),
            'dob': _dob.text.trim(),
            'gender': _gender == 'Select' ? '' : _gender,
            'address': _address.text.trim(),
            'city': _city.text.trim(),
            'state': _state.text.trim(),
            'zipCode': _zipCode.text.trim(),
            'country': _country.text.trim(),
            'aadhaarNumber': _aadhaarNumber.text.trim(),
            'panNumber': _panNumber.text.trim(),
            'uanNumber': _uanNumber.text.trim(),
          },
        );
      case 1:
        err = await cubit.saveFormTask(
          stepIndex: 1,
          taskCode: 'PERSONAL_DETAILS',
          values: {
            'designation': _designation.text.trim(),
            'department': _department == 'Select Department' ? '' : _department,
            'joiningDate': _joiningDate.text.trim(),
            'officeLocation': _officeLocation == 'Select Location' ? '' : _officeLocation,
            'reportingManager': _reportingManager.text.trim(),
            'annualSalary': _annualSalary.text.trim(),
          },
        );
      case 2:
        final serialized = [
          for (final e in _educations)
            {
              'qualification': e.qualification,
              'institute': e.institute.text.trim(),
              'course': e.course.text.trim(),
              'passingYear': e.passingYear.text.trim(),
              'score': e.score.text.trim(),
            },
        ];
        err = await cubit.saveFormTask(
          stepIndex: 2,
          taskCode: 'EDUCATION_HISTORY',
          values: {
            'count': '${serialized.length}',
            'educationJson': jsonEncode(serialized),
            if (serialized.isNotEmpty) 'highestQualification': serialized.first['qualification']!,
          },
        );
      case 3:
        err = await cubit.saveFormTask(
          stepIndex: 3,
          taskCode: 'PREVIOUS_EMPLOYMENT',
          values: {
            'totalExperience': _totalExperience.text.trim(),
            'previousCompanies': _previousCompanies.text.trim(),
            'keySkills': _keySkills.text.trim(),
          },
        );
      case 4:
        err = await cubit.saveFormTask(
          stepIndex: 4,
          taskCode: 'BANK_ACCOUNT',
          values: {
            'bankName': _bankName.text.trim(),
            'accountNumber': _accountNumber.text.trim(),
            'ifscCode': _ifscCode.text.trim().toUpperCase(),
            'accountHolder': _accountHolder.text.trim(),
            'accountType': _accountType == 'Select Type' ? '' : _accountType,
          },
        );
      case 5:
        err = await cubit.saveFormTask(
          stepIndex: 5,
          taskCode: 'ADDRESS_EMERGENCY',
          values: {
            'contactName': _emergencyName.text.trim(),
            'relationship': _emergencyRelation.text.trim(),
            'phone': _emergencyPhone.text.trim(),
            'address': _emergencyAddress.text.trim(),
          },
        );
      case 6:
      case 7:
        cubit.goToStep(step + 1);
        return;
      case 8:
        if (!(_agreeTerms && _agreeConfidentiality && _agreeBgCheck && _agreeAuthorized && _agreeAccurate)) {
          AppSnackbar.error(context, 'Please accept all 5 declarations before submitting.');
          return;
        }
        err = await cubit.submitFinalAgreements({
          'agreement_terms': 'true',
          'agreement_confidentiality': 'true',
          'agreement_bgCheck': 'true',
          'agreement_authorized': 'true',
          'agreement_accurate': 'true',
        });
        if (err == null && mounted) {
          AppSnackbar.success(context, 'Onboarding submitted! HR will verify your profile & documents.');
        }
        return;
    }

    if (err != null && mounted) {
      AppSnackbar.error(context, err);
    }
  }

  Future<void> _signOut() async {
    final bloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Your saved onboarding progress stays safely stored.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Logout')),
        ],
      ),
    );
    if (confirmed == true) bloc.add(const AuthSignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return BlocConsumer<OnboardingWizardCubit, OnboardingWizardState>(
      listener: (context, state) {
        if (!state.loading && state.error == null) {
          _hydrateFromServer(state.data);
        }
      },
      builder: (context, state) {
        final cubit = context.read<OnboardingWizardCubit>();
        return Scaffold(
          appBar: widget.standalone
              ? AppBar(title: const Text('Employee Onboarding'))
              : BrandAppBar(
                  actions: [
                    const SearchButton(),
                    const NotificationBell(),
                    IconButton(
                      tooltip: 'Logout',
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ],
                ),
          body: state.loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Employee Onboarding',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.data.jobTitle.isNotEmpty
                                ? 'Complete your profile & upload documents • ${state.data.jobTitle}'
                                : 'Complete your profile & upload documents',
                            style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value: (state.displayPercent / 100).clamp(0.06, 1.0),
                              minHeight: 7,
                              backgroundColor: palette.surfaceMuted,
                              valueColor: AlwaysStoppedAnimation(palette.accent),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${state.step + 1}/9',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: palette.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' • ${state.displayPercent}% Complete',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 42,
                      color: theme.brightness == Brightness.dark ? palette.surfaceMuted : const Color(0xFFF7F7F8),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                        itemCount: _stepTabs.length,
                        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final active = index == state.step;
                          final completed = state.completedSteps.contains(index);
                          return InkWell(
                            onTap: state.saving ? null : () => cubit.goToStep(index),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? theme.colorScheme.surface : Colors.transparent,
                                border: Border(
                                  top: BorderSide(
                                    color: active ? palette.accent : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (completed && !active) ...[
                                    Icon(Icons.check_circle_rounded, size: 13, color: palette.success),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    _stepTabs[index],
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                      color: active ? palette.textPrimary : palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Divider(height: 1, color: palette.border),
                    Expanded(
                      child: state.submitted
                          ? _SubmittedBanner(onReview: () => cubit.goToStep(0))
                          : RefreshIndicator(
                              onRefresh: cubit.load,
                              child: ListView(
                                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.page,
                                  AppSpacing.md,
                                  AppSpacing.page,
                                  AppSpacing.xl,
                                ),
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 13,
                                        backgroundColor: const Color(0xFF4B5563),
                                        child: Text(
                                          '${state.step + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          _stepTitles[state.step],
                                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ..._buildStepBody(context, cubit, state),
                                ],
                              ),
                            ),
                    ),
                    if (!state.submitted)
                      Container(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.md),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          border: Border(top: BorderSide(color: palette.border)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextButton.icon(
                                onPressed: state.step == 0 || state.saving ? null : () => cubit.goToStep(state.step - 1),
                                style: TextButton.styleFrom(
                                  backgroundColor: theme.brightness == Brightness.dark
                                      ? palette.surfaceMuted
                                      : const Color(0xFFF3F4F6),
                                  foregroundColor: palette.textSecondary,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                                ),
                                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                                label: const Text('Previous', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: FilledButton(
                                key: const Key('onboarding_next_button'),
                                onPressed: state.saving ? null : () => _handleNext(cubit, state.step),
                                style: FilledButton.styleFrom(
                                  backgroundColor: palette.accent,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                                ),
                                child: state.saving
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          if (state.step == 8) ...[
                                            const Icon(Icons.check_box_outlined, size: 18),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            state.step == 8 ? 'Submit' : 'Next',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                          if (state.step < 8) const Icon(Icons.chevron_right_rounded, size: 18),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  InputDecoration _dec(BuildContext context, {String? hint, Widget? suffix}) {
    final palette = context.palette;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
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
  }

  Widget _field(
    BuildContext context,
    String label,
    TextEditingController controller, {
    bool required = true,
    String? hint,
    TextInputType? keyboard,
    int maxLines = 1,
    VoidCallback? onTap,
    Widget? suffix,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _OnbLabel(label, required: required),
            const SizedBox(height: 5),
            TextField(
              controller: controller,
              readOnly: onTap != null,
              onTap: onTap,
              keyboardType: keyboard,
              maxLines: maxLines,
              decoration: _dec(context, hint: hint, suffix: suffix),
            ),
          ],
        ),
      );

  List<Widget> _buildStepBody(
    BuildContext context,
    OnboardingWizardCubit cubit,
    OnboardingWizardState state,
  ) {
    final palette = context.palette;
    final theme = Theme.of(context);

    switch (state.step) {
      case 0: // Personal Info
        return [
          _field(context, 'First Name', _firstName, hint: 'Enter first name'),
          _field(context, 'Last Name', _lastName, hint: 'Enter last name'),
          _field(context, 'Email', _email, hint: 'name@example.com', keyboard: TextInputType.emailAddress),
          _field(context, 'Phone', _phone, hint: '+91 9876543210', keyboard: TextInputType.phone),
          _field(
            context,
            'Date of Birth',
            _dob,
            hint: 'DD-MM-YYYY',
            onTap: () => _pickDateInto(_dob),
            suffix: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
          const _OnbLabel('Gender'),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            isExpanded: true,
            decoration: _dec(context),
            items: const [
              DropdownMenuItem(value: 'Select', child: Text('Select')),
              DropdownMenuItem(value: 'Male', child: Text('Male')),
              DropdownMenuItem(value: 'Female', child: Text('Female')),
              DropdownMenuItem(value: 'Other', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _gender = v ?? 'Select'),
          ),
          const SizedBox(height: AppSpacing.md),
          _field(context, 'Address', _address, hint: 'House / Street / Locality', maxLines: 2),
          Row(
            children: [
              Expanded(child: _field(context, 'City', _city, hint: 'City')),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _field(context, 'State', _state, hint: 'State')),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field(context, 'Zip Code', _zipCode, hint: 'PIN code', keyboard: TextInputType.number)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _field(context, 'Country', _country, hint: 'India')),
            ],
          ),
          _field(context, 'Aadhar Number', _aadhaarNumber, hint: '12-digit Aadhaar', keyboard: TextInputType.number),
          _field(context, 'PAN Number', _panNumber, hint: 'ABCDE1234F'),
          _field(context, 'UAN Number', _uanNumber, required: false, hint: 'Optional PF UAN'),
        ];

      case 1: // Employment
        return [
          _field(context, 'Designation', _designation, hint: 'Job Title'),
          const _OnbLabel('Department'),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            initialValue: _department,
            isExpanded: true,
            decoration: _dec(context),
            items: [
              for (final opt in _departmentOptions)
                DropdownMenuItem(value: opt, child: Text(opt)),
            ],
            onChanged: (v) => setState(() => _department = v ?? 'Select Department'),
          ),
          const SizedBox(height: AppSpacing.md),
          _field(
            context,
            'Joining Date',
            _joiningDate,
            hint: 'dd/mm/yyyy',
            onTap: () => _pickDateInto(_joiningDate, initial: DateTime.now()),
            suffix: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
          const _OnbLabel('Office Location'),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            initialValue: _officeLocation,
            isExpanded: true,
            decoration: _dec(context),
            items: [
              for (final opt in _locationOptions)
                DropdownMenuItem(value: opt, child: Text(opt)),
            ],
            onChanged: (v) => setState(() => _officeLocation = v ?? 'Select Location'),
          ),
          const SizedBox(height: AppSpacing.md),
          _field(context, 'Reporting Manager', _reportingManager, hint: 'Manager name'),
          _field(context, 'Annual Salary (₹)', _annualSalary, hint: 'Amount', keyboard: TextInputType.number),
        ];

      case 2: // Education
        return [
          Container(
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? palette.accent.withValues(alpha: 0.14)
                  : const Color(0xFFFEF4F3),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: palette.accent, width: 3.5)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('📚', style: TextStyle(fontSize: 15)),
                      const SizedBox(width: 6),
                      Text(
                        'Add multiple qualifications',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You can add education history for all your qualifications',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (idx, edu) in _educations.indexed) ...[
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? palette.card : const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(border: Border(left: BorderSide(color: const Color(0xFF5CB85C), width: 3.5))),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Qualification #${idx + 1}',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (_educations.length > 1)
                          TextButton(
                            onPressed: () => setState(() {
                              edu.dispose();
                              _educations.removeAt(idx);
                            }),
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFEA4C3E),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                            ),
                            child: const Text('Remove', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _OnbLabel('Qualification'),
                    const SizedBox(height: 5),
                    DropdownButtonFormField<String>(
                      initialValue: edu.qualification,
                      isExpanded: true,
                      decoration: _dec(context),
                      items: const [
                        DropdownMenuItem(value: 'Select Qualification', child: Text('Select Qualification')),
                        DropdownMenuItem(value: '10th / SSC', child: Text('10th / SSC')),
                        DropdownMenuItem(value: '12th / HSC', child: Text('12th / HSC')),
                        DropdownMenuItem(value: 'Diploma', child: Text('Diploma')),
                        DropdownMenuItem(value: "Bachelor's Degree", child: Text("Bachelor's Degree")),
                        DropdownMenuItem(value: "Master's Degree", child: Text("Master's Degree")),
                        DropdownMenuItem(value: 'MBA', child: Text('MBA')),
                        DropdownMenuItem(value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (v) => setState(() => edu.qualification = v ?? edu.qualification),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _field(context, 'University/Institute', edu.institute, hint: 'Institution name'),
                    _field(context, 'Course Name', edu.course, hint: 'Degree/Course'),
                    _field(context, 'Passing Year', edu.passingYear, hint: 'Year', keyboard: TextInputType.number),
                    _field(context, 'CGPA/Percentage', edu.score, hint: 'e.g., 8.5'),
                  ],
                ),
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => setState(() => _educations.add(_EducationEntry())),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF66B86C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
              ),
              child: const Text('+ Add Another Qualification', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ];

      case 3: // Experience
        return [
          _field(context, 'Total Experience (Year)', _totalExperience, hint: 'Years', keyboard: TextInputType.number),
          _field(context, 'Previous Companies', _previousCompanies, hint: 'List previous employers...', maxLines: 4),
          _field(context, 'Key Skills', _keySkills, hint: 'Skills separated by commas...', maxLines: 4),
        ];

      case 4: // Bank
        return [
          _field(context, 'Bank Name', _bankName, hint: 'Bank name'),
          _field(context, 'Account Number', _accountNumber, hint: 'Account number', keyboard: TextInputType.number),
          _field(context, 'IFSC Code', _ifscCode, hint: 'IFSC code'),
          _field(context, 'Account Holder Name', _accountHolder, hint: 'Name'),
          const _OnbLabel('Account Type'),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            initialValue: _accountType,
            isExpanded: true,
            decoration: _dec(context),
            items: const [
              DropdownMenuItem(value: 'Select Type', child: Text('Select Type')),
              DropdownMenuItem(value: 'Savings', child: Text('Savings')),
              DropdownMenuItem(value: 'Current', child: Text('Current')),
              DropdownMenuItem(value: 'Salary', child: Text('Salary')),
            ],
            onChanged: (v) => setState(() => _accountType = v ?? _accountType),
          ),
        ];

      case 5: // Emergency
        return [
          _field(context, 'Contact Name', _emergencyName, hint: 'Full name'),
          _field(context, 'Relationship', _emergencyRelation, hint: 'e.g., Spouse, Parent'),
          _field(context, 'Phone Number', _emergencyPhone, hint: '10-digit number', keyboard: TextInputType.phone),
          _field(context, 'Address', _emergencyAddress, hint: 'Contact address', maxLines: 4),
        ];

      case 6: // Edu Docs
        return [
          for (final slot in eduDocSlots)
            _UploadSlotCard(
              slot: slot,
              uploadedFileName: state.data.uploadedFileName(slot.categoryCode),
              uploading: state.uploadingCategory == slot.categoryCode,
              onTap: () => _pickAndUpload(cubit, slot, 6),
            ),
        ];

      case 7: // Identity Docs
        return [
          for (final slot in identityDocSlots)
            _UploadSlotCard(
              slot: slot,
              uploadedFileName: state.data.uploadedFileName(slot.categoryCode),
              uploading: state.uploadingCategory == slot.categoryCode,
              onTap: () => _pickAndUpload(cubit, slot, 7),
            ),
        ];

      case 8: // Agreements
      default:
        return [
          Container(
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                  : const Color(0xFFFFF7EC),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: Color(0xFFF59E0B), width: 3.5)),
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Important',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: const Color(0xFFD97706),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'I declare that all information provided is accurate and complete. I authorize background verification and agree to company policies.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.brightness == Brightness.dark ? palette.textSecondary : const Color(0xFF78716C),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _AgreementCheck(
            label: 'I accept Terms & Conditions',
            value: _agreeTerms,
            onChanged: (v) => setState(() => _agreeTerms = v),
          ),
          _AgreementCheck(
            label: 'I agree to confidentiality policy',
            value: _agreeConfidentiality,
            onChanged: (v) => setState(() => _agreeConfidentiality = v),
          ),
          _AgreementCheck(
            label: 'Authorize background check',
            value: _agreeBgCheck,
            onChanged: (v) => setState(() => _agreeBgCheck = v),
          ),
          _AgreementCheck(
            label: 'I am legally authorized to work',
            value: _agreeAuthorized,
            onChanged: (v) => setState(() => _agreeAuthorized = v),
          ),
          _AgreementCheck(
            label: 'All info is accurate & complete',
            value: _agreeAccurate,
            onChanged: (v) => setState(() => _agreeAccurate = v),
          ),
        ];
    }
  }
}

class _OnbLabel extends StatelessWidget {
  const _OnbLabel(this.text, {this.required = true});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return RichText(
      text: TextSpan(
        text: text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
        children: [
          if (required)
            TextSpan(
              text: '*',
              style: TextStyle(color: palette.accent, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _UploadSlotCard extends StatelessWidget {
  const _UploadSlotCard({
    required this.slot,
    required this.uploadedFileName,
    required this.uploading,
    required this.onTap,
  });

  final OnboardingDocSlot slot;
  final String? uploadedFileName;
  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final uploaded = uploadedFileName != null && uploadedFileName!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: uploaded ? palette.success.withValues(alpha: 0.06) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: uploading ? null : onTap,
          child: CustomPaint(
            painter: _DashedRRectPainter(
              color: uploaded ? palette.success : palette.border,
              strokeWidth: uploaded ? 1.5 : 1.1,
              radius: AppRadius.sm,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.lg),
              child: Column(
                children: [
                  if (uploading)
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(slot.emoji, style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            slot.label,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (uploaded) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(Icons.check_circle_rounded, color: palette.success, size: 18),
                        ],
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    uploaded ? 'Uploaded: $uploadedFileName (tap to replace)' : slot.subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: uploaded ? palette.success : palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 5.0;
    const dashGap = 3.5;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth || oldDelegate.radius != radius;
}

class _AgreementCheck extends StatelessWidget {
  const _AgreementCheck({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: dark ? palette.surfaceMuted : const Color(0xFFF5F6F7),
        border: value ? Border.all(color: palette.accent.withValues(alpha: 0.45)) : null,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: (v) => onChanged(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        dense: true,
        title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}

class _SubmittedBanner extends StatelessWidget {
  const _SubmittedBanner({required this.onReview});

  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: palette.success.withValues(alpha: 0.14),
              child: Icon(Icons.check_circle_rounded, size: 42, color: palette.success),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Onboarding Submitted!',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Thank you for completing your details and uploading your documents. Kapsons HR is reviewing your onboarding profile.',
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: onReview,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Review / Update Details'),
            ),
          ],
        ),
      ),
    );
  }
}
