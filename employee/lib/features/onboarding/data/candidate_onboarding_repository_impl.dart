import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../domain/candidate_onboarding_repository.dart';
import '../domain/onboarding_wizard_models.dart';

class CandidateOnboardingRepositoryImpl implements CandidateOnboardingRepository {
  CandidateOnboardingRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<CandidateOnboardingData> load() async {
    try {
      final json = await _api.getObject('api/candidate/v1/me');
      final onboarding = json.objectOrNull('onboarding');
      if (onboarding != null) {
        return _parseOnboarding(
          onboarding,
          candidateName: json.string('candidateName'),
          email: json.string('email'),
        );
      }
      return CandidateOnboardingData(
        candidateName: json.string('candidateName'),
        email: json.string('email'),
      );
    } on Object {
      // Fallback for employee accounts opening onboarding from Menu.
      final json = await _api.getObject('api/mobile/v1/me/onboarding');
      return _parseOnboarding(json);
    }
  }

  @override
  Future<void> submitForm({
    required int onboardingId,
    required int taskId,
    required Map<String, String> values,
  }) async {
    await _api.post(
      'api/candidate/v1/onboarding/$onboardingId/tasks/$taskId/form',
      body: {'values': values},
    );
  }

  @override
  Future<void> uploadDocument({
    required int onboardingId,
    required String categoryCode,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    await _api.postMultipart(
      'api/candidate/v1/onboarding/$onboardingId/documents/${Uri.encodeComponent(categoryCode)}',
      formData,
    );
  }

  static CandidateOnboardingData _parseOnboarding(
    JsonReader json, {
    String candidateName = '',
    String email = '',
  }) {
    final tasks = json.objects('tasks').map((t) {
      final rawValues = t.objectOrNull('formValues');
      final values = <String, String>{};
      if (rawValues != null) {
        for (final entry in rawValues.raw.entries) {
          if (entry.value != null) {
            values[entry.key] = '${entry.value}';
          }
        }
      }
      return CandidateTaskDto(
        id: t.integer('id'),
        code: t.string('code'),
        title: t.string('title'),
        taskType: t.string('taskType', 'Form'),
        ownerKind: t.string('ownerKind', 'Candidate'),
        isRequired: t.boolean('isRequired', true),
        status: t.string('status', 'Pending'),
        documentFileName: t.stringOrNull('documentFileName'),
        formValues: values,
      );
    }).toList();

    final docs = json.objects('documents').map((d) {
      return UploadedOnboardingDoc(
        categoryCode: d.string('categoryCode'),
        fileName: d.string('fileName', 'Document'),
        sizeBytes: d.integer('sizeBytes'),
      );
    }).toList();

    final idVal = json.integer('id');
    return CandidateOnboardingData(
      onboardingId: idVal > 0 ? idVal : null,
      candidateName: candidateName,
      email: email,
      jobTitle: json.string('jobTitle'),
      stage: json.string('stage', 'InProgress'),
      joiningOn: json.date('joiningOn'),
      completionPercent: json.integer('completionPercent'),
      tasks: tasks,
      documents: docs,
    );
  }
}
