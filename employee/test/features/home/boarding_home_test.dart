import 'package:flutter_test/flutter_test.dart';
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
}
