import 'dart:typed_data';

import 'onboarding_wizard_models.dart';

abstract class CandidateOnboardingRepository {
  /// Loads the candidate's onboarding progress (`GET api/candidate/v1/me`) or falls back to
  /// `GET api/mobile/v1/me/onboarding` when opened by an Employee account.
  Future<CandidateOnboardingData> load();

  /// Submits form values for a specific onboarding task (`POST api/candidate/v1/onboarding/{id}/tasks/{taskId}/form`).
  Future<void> submitForm({
    required int onboardingId,
    required int taskId,
    required Map<String, String> values,
  });

  /// Uploads a document by category code (`POST api/candidate/v1/onboarding/{id}/documents/{categoryCode}`).
  Future<void> uploadDocument({
    required int onboardingId,
    required String categoryCode,
    required String fileName,
    required Uint8List bytes,
  });

  /// Loads saved 9-step wizard draft (`GET api/candidate/v1/onboarding/draft`) for cross-device resume.
  Future<({int currentStep, Map<String, dynamic> stepData, bool isSubmitted})?> loadDraft();

  /// Saves current 9-step wizard draft (`PUT api/candidate/v1/onboarding/draft`).
  Future<void> saveDraft({
    required int currentStep,
    required Map<String, dynamic> stepData,
    bool isSubmitted = false,
  });
}
