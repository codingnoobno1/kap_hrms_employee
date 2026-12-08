import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/json/json_reader.dart';
import 'package:kapson_hrms/features/manage/data/recruitment_repository_impl.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_models.dart';
import 'package:kapson_hrms/features/manage/presentation/pages/create_job_page.dart';
import 'package:kapson_hrms/features/manage/presentation/widgets/shortlist_credentials_dialog.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(
      const CreateJobInput(
        title: 'Store Manager',
        department: 'Retail Operations',
        location: 'Chandigarh',
        employmentType: 'Full-time',
      ),
    );
  });

  test('parseApplication handles flat backend ApplicationListItemDto JSON', () {
    final parsed = RecruitmentRepositoryImpl.parseApplication(
      JsonReader(const {
        'id': 42,
        'jobOpeningId': 9,
        'jobTitle': 'Store Manager',
        'department': 'Retail Operations',
        'candidateId': 18,
        'candidateName': 'Ananya Sharma',
        'email': 'ananya@example.com',
        'phone': '+91 9876543210',
        'rating': 4.5,
        'stage': 'Applied',
        'stageTone': 'info',
        'appliedUtc': '2026-12-05T10:00:00Z',
      }),
    );

    expect(parsed.id, '42');
    expect(parsed.jobId, 9);
    expect(parsed.candidate.id, '18');
    expect(parsed.candidate.displayName, 'Ananya Sharma');
    expect(parsed.email, 'ananya@example.com');
    expect(parsed.phone, '+91 9876543210');
    expect(parsed.stage.code, 'Applied');
    expect(parsed.stage.tone, 'info');
    expect(parsed.isUndecided, isTrue);
  });

  testWidgets('CreateJobPage submits Active opening to repository', (tester) async {
    final repo = MockRecruitmentRepository();
    when(() => repo.createJob(any())).thenAnswer(
      (_) async => const CreateJobResult(
        id: '15',
        status: 'Active',
        slug: 'visual-merchandiser',
        isPublished: true,
        message: 'Published to Careers.',
      ),
    );

    await pumpScreen(tester, CreateJobPage(repository: repo), session: hrSession);
    await tester.enterText(find.byKey(const Key('create_job_title')), 'Visual Merchandiser');
    await tester.enterText(find.byKey(const Key('create_job_location')), 'Chandigarh');
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Submit Job'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Submit Job'));
    await settle(tester);

    final captured = verify(() => repo.createJob(captureAny())).captured.single as CreateJobInput;
    expect(captured.title, 'Visual Merchandiser');
    expect(captured.location, 'Chandigarh');
    expect(captured.status, 'Active');
  });

  testWidgets('showShortlistCredentialsDialog displays temp login ID, password and download URL', (tester) async {
    const creds = OnboardingCredentials(
      candidateName: 'Ananya Sharma',
      loginId: 'KAP-ONB-0042',
      email: 'ananya@example.com',
      temporaryPassword: 'Kapsons#9988',
      downloadUrl: 'https://app-kapson-dev-um4u7q.azurewebsites.net/download',
      emailSent: false,
    );

    await pumpScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showShortlistCredentialsDialog(context, creds),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
      session: hrSession,
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Candidate Shortlisted'), findsOneWidget);
    expect(find.text('KAP-ONB-0042'), findsOneWidget);
    expect(find.text('Kapsons#9988'), findsOneWidget);
    expect(find.text('Copy All'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });
}
