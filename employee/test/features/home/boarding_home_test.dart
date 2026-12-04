import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/theme/app_theme.dart';
import 'package:kapson_hrms/core/theme/app_tokens.dart';
import 'package:kapson_hrms/features/home/presentation/cubit/work_phase_cubit.dart';
import 'package:kapson_hrms/features/home/presentation/pages/boarding_home.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_models.dart';

const _joining = Onboarding(
  hasOnboarding: true,
  stage: 'InProgress',
  jobTitle: 'Sales Associate',
  completionPercent: 40,
  outstandingRequiredCount: 2,
  tasks: [
    OnboardingTask(title: 'PAN card', owner: 'Candidate', isRequired: true, status: 'Pending', tone: 'warning'),
    OnboardingTask(title: 'Background verification', owner: 'Hr', isRequired: true, status: 'Pending', tone: 'info'),
  ],
);

void main() {
  test('the work home opens only after HR sets onboarded', () {
    expect(const Onboarding().isBoarding, isFalse);
    expect(const Onboarding(onboarded: true).isBoarding, isFalse);
    expect(_joining.isBoarding, isTrue);
    expect(const Onboarding(hasOnboarding: true, stage: 'Completed').isBoarding, isTrue);
    expect(const Onboarding(hasOnboarding: true, stage: 'Completed', onboarded: true).isBoarding, isFalse);
    expect(const OnboardingTask(title: 'PAN', owner: 'Candidate').isMine, isTrue);
    expect(const OnboardingTask(title: 'Check', owner: 'Hr').isMine, isFalse);
  });

  testWidgets('the joining home shows your tasks and HR tasks, and hides pay', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(ThemePreset.kapsons),
      home: const Scaffold(body: SingleChildScrollView(child: BoardingHome(onboarding: _joining, lens: BoardingLens.overview))),
    ));

    expect(find.text('STILL JOINING'), findsOneWidget);
    expect(find.text('Welcome guide'), findsOneWidget);
    expect(find.text('PAN card'), findsOneWidget);
    expect(find.text('Background verification'), findsOneWidget);
    expect(find.text('Salary Slip'), findsNothing);
    expect(find.textContaining('Attendance, leave and pay'), findsOneWidget);
  });

  testWidgets('the Yours tab keeps HR tasks off the list', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(ThemePreset.kapsons),
      home: const Scaffold(body: SingleChildScrollView(child: BoardingHome(onboarding: _joining, lens: BoardingLens.yours))),
    ));

    expect(find.text('PAN card'), findsOneWidget);
    expect(find.text('Background verification'), findsNothing);
  });
}
