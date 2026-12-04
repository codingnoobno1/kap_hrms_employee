abstract final class Routes {
  // Auth
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const changePassword = '/change-password';

  // Tabs (shell branches)
  static const home = '/';
  static const manage = '/manage';
  static const interviews = '/interviews';

  // Pushed over the shell
  static const notifications = '/notifications';
  static const applicants = '/applicants';
  static const applicantsSearch = '/applicants?search=1';
  static const stalledApplicants = '/applicants?filter=pending';
  static const rejectedApplicants = '/applicants?filter=rejected';
  static const profile = '/profile';
  static const settings = '/settings';
}
