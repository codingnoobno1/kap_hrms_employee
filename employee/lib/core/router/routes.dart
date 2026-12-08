abstract final class Routes {
  // Auth
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const changePassword = '/change-password';

  // Tabs (shell branches)
  static const home = '/';
  static const leave = '/leave';
  static const attendance = '/attendance';
  static const menu = '/menu';
  static const manage = '/manage';
  static const interviews = '/interviews';

  // Pushed over the shell
  static const notifications = '/notifications';
  static const fullMonth = '/attendance-month';
  static const analytics = '/attendance-analytics';
  static const applyLeave = '/apply-leave';
  static const themeSettings = '/settings/appearance';
  static const securitySettings = '/settings/security';
  static const profile = '/profile';
  static const salary = '/salary';
  static const salarySlip = '/salary-slip';
  static const bank = '/bank';
  static const onboarding = '/onboarding';
  static const joiningGuide = '/joining-guide';
  static const search = '/search';
  static const company = '/company';

  // Presence and approvals
  static const gatePasses = '/gate-passes';
  static const applyGatePass = '/gate-passes/apply';
  static const goingOut = '/going-out';
  static const declareOut = '/going-out/declare';
  static const corrections = '/corrections';
  static const requestCorrection = '/corrections/new';
  static const onDuty = '/on-duty';
  static const applyOnDuty = '/on-duty/apply';

  /// `?tab=leave|passes|corrections|onDuty`
  static const approvals = '/approvals';

  // HR Drawer recruitment queues
  static const stalledApplicants = '/applicants/stalled';
  static const rejectedApplicants = '/applicants/rejected';
}
