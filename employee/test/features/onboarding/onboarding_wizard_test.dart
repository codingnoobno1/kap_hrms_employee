import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/di/injection.dart';
import 'package:kapson_hrms/features/auth/domain/entities/auth_session.dart';
import 'package:kapson_hrms/features/home/presentation/pages/home_page.dart';
import 'package:kapson_hrms/features/onboarding/domain/candidate_onboarding_repository.dart';
import 'package:kapson_hrms/features/onboarding/domain/onboarding_wizard_models.dart';
import 'package:kapson_hrms/features/onboarding/presentation/pages/onboarding_wizard_page.dart';

import '../../helpers/pump.dart';

class _InMemoryOnboardingRepo implements CandidateOnboardingRepository {
  @override
  Future<({int currentStep, Map<String, dynamic> stepData, bool isSubmitted})?> loadDraft() async => null;

  @override
  Future<void> saveDraft({
    required int currentStep,
    required Map<String, dynamic> stepData,
    bool isSubmitted = false,
  }) async {}
  final submittedForms = <(int, int, Map<String, String>)>[];

  @override
  Future<CandidateOnboardingData> load() async => const CandidateOnboardingData(
        onboardingId: 55,
        candidateName: 'Ananya Sharma',
        email: 'ananya@example.com',
        jobTitle: 'Store Manager',
        stage: 'InProgress',
        completionPercent: 10,
        tasks: [
          CandidateTaskDto(id: 10, code: 'PERSONAL_DETAILS', title: 'Personal Details'),
          CandidateTaskDto(id: 11, code: 'EDUCATION_HISTORY', title: 'Education History'),
          CandidateTaskDto(id: 12, code: 'PREVIOUS_EMPLOYMENT', title: 'Previous Employment'),
          CandidateTaskDto(id: 13, code: 'BANK_ACCOUNT', title: 'Bank Account'),
          CandidateTaskDto(id: 14, code: 'ADDRESS_EMERGENCY', title: 'Emergency Contact'),
        ],
      );

  @override
  Future<void> submitForm({
    required int onboardingId,
    required int taskId,
    required Map<String, String> values,
  }) async {
    submittedForms.add((onboardingId, taskId, values));
  }

  @override
  Future<void> uploadDocument({
    required int onboardingId,
    required String categoryCode,
    required String fileName,
    required Uint8List bytes,
  }) async {}
}

const _candidateSession = AuthSession(
  userName: 'KAP-ONB-0042',
  displayName: 'Ananya Sharma',
  portal: 'Candidate',
);

void main() {
  late _InMemoryOnboardingRepo repo;

  setUp(() {
    repo = _InMemoryOnboardingRepo();
    sl.registerSingleton<CandidateOnboardingRepository>(repo);
  });

  tearDown(sl.reset);

  testWidgets('Candidate session opens directly into 9-step Employee Onboarding wizard', (tester) async {
    await pumpScreen(tester, const HomePage(), session: _candidateSession);
    await settle(tester);

    expect(find.byType(OnboardingWizardPage), findsOneWidget);
    expect(find.text('Employee Onboarding'), findsOneWidget);
    expect(find.text('Personal Info'), findsOneWidget);

    // Step 1 is pre-hydrated with Ananya Sharma / ananya@example.com; tapping Next saves & moves to Step 2.
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await settle(tester);

    expect(repo.submittedForms, hasLength(1));
    expect(repo.submittedForms.first.$1, 55);
    expect(repo.submittedForms.first.$2, 10);
    expect(repo.submittedForms.first.$3['firstName'], 'Ananya');
    expect(find.text('Select Department'), findsOneWidget);

    // Jump to Step 7 (Edu Docs), Step 8 (Docs), and Step 9 (Agreement)
    final tabBarScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Edu Docs'), 150, scrollable: tabBarScroll);
    await tester.tap(find.text('Edu Docs'));
    await settle(tester);
    expect(find.text('10th Certificate'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Docs'), 150, scrollable: tabBarScroll);
    await tester.tap(find.text('Docs'));
    await settle(tester);
    expect(find.text('Aadhar Card'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Agreement'), 150, scrollable: tabBarScroll);
    await tester.tap(find.text('Agreement'));
    await settle(tester);
    expect(find.text('I accept Terms & Conditions'), findsOneWidget);
  });
}
