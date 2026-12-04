import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hr/app.dart';
import 'package:kapson_hr/core/di/injection.dart';
import 'package:kapson_hr/core/storage/preferences_store.dart';
import 'package:kapson_hr/core/theme/theme_cubit.dart';
import 'package:kapson_hr/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hr/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hr/features/recruitment/domain/recruitment_repository.dart';

import '../../tool/preview_main.dart';

/// The preview has its own DI. If a service is added to `configureDependencies` and not
/// here, the preview crashes on start; this catches it first.
void main() {
  setUp(registerPreviewDependencies);
  tearDown(sl.reset);

  test('registers every service the app and its screens resolve', () {
    final required = <String, bool Function()>{
      'PreferencesStore': sl.isRegistered<PreferencesStore>,
      'AuthBloc': sl.isRegistered<AuthBloc>,
      'ThemeCubit': sl.isRegistered<ThemeCubit>,
      'RecruitmentRepository': sl.isRegistered<RecruitmentRepository>,
      'NotificationsRepository': sl.isRegistered<NotificationsRepository>,
    };
    expect([for (final e in required.entries) if (!e.value()) e.key], isEmpty);
  });

  testWidgets('the preview app starts signed in, on Home, without errors', (tester) async {
    await tester.pumpWidget(const KapsonHrApp());
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Interview Schedule'), findsOneWidget);
  });
}
