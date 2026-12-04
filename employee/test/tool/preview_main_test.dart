import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/app.dart';
import 'package:kapson_hrms/core/di/injection.dart';
import 'package:kapson_hrms/core/storage/preferences_store.dart';
import 'package:kapson_hrms/core/theme/theme_cubit.dart';
import 'package:kapson_hrms/features/app_gate/data/app_lock_service.dart';
import 'package:kapson_hrms/features/app_gate/data/app_status_service.dart';
import 'package:kapson_hrms/features/attendance/data/attendance_reports.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_repository.dart';
import 'package:kapson_hrms/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:kapson_hrms/features/home/domain/home_repository.dart';
import 'package:kapson_hrms/features/interviews/domain/interviews_repository.dart';
import 'package:kapson_hrms/features/leave/domain/leave_repository.dart';
import 'package:kapson_hrms/features/manage/domain/recruitment_repository.dart';
import 'package:kapson_hrms/features/menu/domain/self_service_repository.dart';
import 'package:kapson_hrms/features/notifications/domain/notifications_repository.dart';
import 'package:kapson_hrms/features/presence/domain/presence_repository.dart';
import 'package:kapson_hrms/features/search/domain/search_models.dart';

import '../../tool/preview_main.dart';

/// The preview entry point has its own DI. When a service is added to the app's
/// `configureDependencies` and the preview is not updated, the preview crashes on start
/// ("Object/factory with type X is not registered inside GetIt"). This catches that.
void main() {
  setUp(registerPreviewDependencies);
  tearDown(sl.reset);

  test('registers every service the app and its screens resolve', () {
    final required = <String, bool Function()>{
      'PreferencesStore': sl.isRegistered<PreferencesStore>,
      'AuthBloc': sl.isRegistered<AuthBloc>,
      'ThemeCubit': sl.isRegistered<ThemeCubit>,
      'AppStatusService': sl.isRegistered<AppStatusService>,
      'AppLockService': sl.isRegistered<AppLockService>,
      'HomeRepository': sl.isRegistered<HomeRepository>,
      'AttendanceRepository': sl.isRegistered<AttendanceRepository>,
      'AttendanceReports': sl.isRegistered<AttendanceReports>,
      'LeaveRepository': sl.isRegistered<LeaveRepository>,
      'NotificationsRepository': sl.isRegistered<NotificationsRepository>,
      'SelfServiceRepository': sl.isRegistered<SelfServiceRepository>,
      'RecruitmentRepository': sl.isRegistered<RecruitmentRepository>,
      'InterviewsRepository': sl.isRegistered<InterviewsRepository>,
      'PresenceRepository': sl.isRegistered<PresenceRepository>,
      'SearchRepository': sl.isRegistered<SearchRepository>,
    };
    final missing = [for (final e in required.entries) if (!e.value()) e.key];
    expect(missing, isEmpty, reason: 'add these to registerPreviewDependencies');
  });

  testWidgets('the preview app starts without errors', (tester) async {
    await tester.pumpWidget(const KapsonApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
  });
}
