import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/theme/app_theme.dart';
import 'package:kapson_hrms/core/theme/app_tokens.dart';
import 'package:kapson_hrms/features/home/presentation/pages/hiring_guide_page.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';

const _joining = Onboarding(
  hasOnboarding: true,
  stage: 'InProgress',
  tasks: [
    OnboardingTask(title: 'PAN card', owner: 'Candidate', status: 'Pending', tone: 'warning'),
    OnboardingTask(title: 'Background verification', owner: 'Hr', status: 'Pending', tone: 'info'),
  ],
);

void main() {
  test('the guide has one screen per hiring step, and tasks stay on their screen', () {
    expect(hiringGuideSteps, hasLength(9));
    final documents = hiringGuideSteps.firstWhere((step) => step.title == 'What to upload');
    final withHr = hiringGuideSteps.firstWhere((step) => step.title == 'What HR finishes');
    final welcome = hiringGuideSteps.first;
    expect(documents.tasksFor(_joining).single.title, 'PAN card');
    expect(withHr.tasksFor(_joining).single.title, 'Background verification');
    expect(welcome.tasksFor(_joining), isEmpty);
  });

  testWidgets('the welcome screen moves forward one hiring step at a time', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(ThemePreset.kapsons),
      home: const HiringGuidePage(onboarding: _joining),
    ));

    expect(find.text('You are joining Kapsons'), findsOneWidget);
    expect(find.text('1 of 9'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Two sides of the same checklist'), findsOneWidget);
    expect(find.text('2 of 9'), findsOneWidget);
  });
}
