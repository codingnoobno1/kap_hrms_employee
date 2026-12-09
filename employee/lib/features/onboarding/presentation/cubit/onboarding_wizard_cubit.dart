import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/candidate_onboarding_repository.dart';
import '../../domain/onboarding_wizard_models.dart';

class OnboardingWizardState extends Equatable {
  const OnboardingWizardState({
    this.loading = true,
    this.saving = false,
    this.uploadingCategory,
    this.step = 0,
    this.data = const CandidateOnboardingData(),
    this.completedSteps = const {},
    this.submitted = false,
    this.error,
  });

  final bool loading;
  final bool saving;
  final String? uploadingCategory;
  final int step;
  final CandidateOnboardingData data;
  final Set<int> completedSteps;
  final bool submitted;
  final String? error;

  int get displayPercent {
    final stepPct = ((completedSteps.length / 9) * 100).round();
    final serverPct = data.completionPercent;
    if (submitted) return 100;
    return stepPct > serverPct ? stepPct : (serverPct > 0 ? serverPct : ((step + 1) * 6).clamp(6, 95));
  }

  OnboardingWizardState copyWith({
    bool? loading,
    bool? saving,
    String? uploadingCategory,
    bool clearUploading = false,
    int? step,
    CandidateOnboardingData? data,
    Set<int>? completedSteps,
    bool? submitted,
    String? error,
    bool clearError = false,
  }) =>
      OnboardingWizardState(
        loading: loading ?? this.loading,
        saving: saving ?? this.saving,
        uploadingCategory: clearUploading ? null : (uploadingCategory ?? this.uploadingCategory),
        step: step ?? this.step,
        data: data ?? this.data,
        completedSteps: completedSteps ?? this.completedSteps,
        submitted: submitted ?? this.submitted,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [
        loading,
        saving,
        uploadingCategory,
        step,
        data,
        completedSteps,
        submitted,
        error,
      ];
}

class OnboardingWizardCubit extends Cubit<OnboardingWizardState> {
  OnboardingWizardCubit(this._repository) : super(const OnboardingWizardState());

  final CandidateOnboardingRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final data = await _repository.load();
      final draft = await _repository.loadDraft();
      final done = _inferCompletedSteps(data);
      final resumeStep = draft != null ? (draft.currentStep - 1).clamp(0, 8) : state.step;
      emit(state.copyWith(
        loading: false,
        data: data,
        step: resumeStep,
        completedSteps: done,
        submitted: (draft?.isSubmitted ?? false) || data.stage.toLowerCase() == 'completed',
      ));
    } on AppException catch (e) {
      emit(state.copyWith(loading: false, error: e.message));
    } on Object {
      emit(state.copyWith(loading: false, error: 'Could not load onboarding details. Pull to retry.'));
    }
  }

  void goToStep(int index) {
    final clamped = index.clamp(0, 8);
    emit(state.copyWith(step: clamped, clearError: true));
  }

  Future<String?> saveFormTask({
    required int stepIndex,
    required String taskCode,
    required Map<String, String> values,
    bool advance = true,
  }) async {
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final onboardingId = state.data.onboardingId;
      final task = state.data.taskByCode(taskCode);
      if (onboardingId != null && task != null) {
        final merged = <String, String>{...task.formValues, ...values};
        await _repository.submitForm(
          onboardingId: onboardingId,
          taskId: task.id,
          values: merged,
        );
      }
      final nextStep1Based = advance ? (stepIndex + 2).clamp(1, 9) : (stepIndex + 1).clamp(1, 9);
      await _repository.saveDraft(
        currentStep: nextStep1Based,
        stepData: {'taskCode': taskCode, ...values},
        isSubmitted: stepIndex >= 8,
      );
      final refreshed = await _safeReload();
      final done = {...state.completedSteps, stepIndex};
      emit(state.copyWith(
        saving: false,
        data: refreshed ?? state.data,
        completedSteps: done,
        step: advance ? (stepIndex + 1).clamp(0, 8) : stepIndex,
      ));
      return null;
    } on AppException catch (e) {
      emit(state.copyWith(saving: false, error: e.message));
      return e.message;
    } on Object {
      const msg = 'Could not save this step. Please try again.';
      emit(state.copyWith(saving: false, error: msg));
      return msg;
    }
  }

  Future<String?> uploadDocument({
    required String categoryCode,
    required String fileName,
    required Uint8List bytes,
    required int stepIndex,
  }) async {
    final onboardingId = state.data.onboardingId;
    if (onboardingId == null) {
      return 'Onboarding checklist is not linked yet. Please contact HR.';
    }
    emit(state.copyWith(uploadingCategory: categoryCode, clearError: true));
    try {
      await _repository.uploadDocument(
        onboardingId: onboardingId,
        categoryCode: categoryCode,
        fileName: fileName,
        bytes: bytes,
      );
      final refreshed = await _safeReload();
      final done = {...state.completedSteps, stepIndex};
      emit(state.copyWith(
        clearUploading: true,
        data: refreshed ?? state.data,
        completedSteps: done,
      ));
      return null;
    } on AppException catch (e) {
      emit(state.copyWith(clearUploading: true, error: e.message));
      return e.message;
    } on Object {
      const msg = 'Document upload failed. Check file size (<10 MB) and format (PDF/JPG/PNG).';
      emit(state.copyWith(clearUploading: true, error: msg));
      return msg;
    }
  }

  Future<String?> submitFinalAgreements(Map<String, String> agreementValues) async {
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final onboardingId = state.data.onboardingId;
      final task = state.data.taskByCode('PERSONAL_DETAILS') ??
          state.data.tasks.where((t) => t.taskType.toLowerCase() == 'form').firstOrNull;
      if (onboardingId != null && task != null) {
        final merged = <String, String>{
          ...task.formValues,
          ...agreementValues,
          'onboarding_submitted_utc': DateTime.now().toUtc().toIso8601String(),
        };
        await _repository.submitForm(
          onboardingId: onboardingId,
          taskId: task.id,
          values: merged,
        );
      }
      final refreshed = await _safeReload();
      emit(state.copyWith(
        saving: false,
        data: refreshed ?? state.data,
        completedSteps: {...state.completedSteps, 8},
        submitted: true,
      ));
      return null;
    } on AppException catch (e) {
      emit(state.copyWith(saving: false, error: e.message));
      return e.message;
    } on Object {
      const msg = 'Could not submit onboarding right now. Please try again.';
      emit(state.copyWith(saving: false, error: msg));
      return msg;
    }
  }

  Future<CandidateOnboardingData?> _safeReload() async {
    try {
      return await _repository.load();
    } on Object {
      return null;
    }
  }

  static Set<int> _inferCompletedSteps(CandidateOnboardingData data) {
    final done = <int>{};
    final personal = data.valuesFor('PERSONAL_DETAILS');
    if (personal['firstName']?.isNotEmpty == true) done.add(0);
    if (personal['designation']?.isNotEmpty == true) done.add(1);
    if (data.taskByCode('EDUCATION_HISTORY')?.isSubmitted ?? false) done.add(2);
    if (data.taskByCode('PREVIOUS_EMPLOYMENT')?.isSubmitted ?? false) done.add(3);
    if (data.taskByCode('BANK_ACCOUNT')?.isSubmitted ?? false) done.add(4);
    if (data.taskByCode('ADDRESS_EMERGENCY')?.isSubmitted ?? false) done.add(5);
    if (eduDocSlots.any((s) => data.uploadedFileName(s.categoryCode) != null)) done.add(6);
    if (identityDocSlots.any((s) => data.uploadedFileName(s.categoryCode) != null)) done.add(7);
    if (personal['agreement_terms'] == 'true') done.add(8);
    return done;
  }
}
