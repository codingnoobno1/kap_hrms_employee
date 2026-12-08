import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../features/app_gate/data/app_lock_service.dart';
import '../../features/app_gate/data/app_status_service.dart';
import '../../features/attendance/data/attendance_reports.dart';
import '../../features/attendance/data/attendance_repository_impl.dart';
import '../../features/attendance/domain/attendance_repository.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/home/data/home_repository_impl.dart';
import '../../features/home/domain/home_repository.dart';
import '../../features/interviews/data/interviews_repository_impl.dart';
import '../../features/interviews/domain/interviews_repository.dart';
import '../../features/leave/data/leave_repository_impl.dart';
import '../../features/leave/domain/leave_repository.dart';
import '../../features/manage/data/recruitment_repository_impl.dart';
import '../../features/manage/domain/recruitment_repository.dart';
import '../../features/menu/data/self_service_repository_impl.dart';
import '../../features/menu/domain/self_service_repository.dart';
import '../../features/notifications/data/notifications_repository_impl.dart';
import '../../features/notifications/domain/notifications_repository.dart';
import '../../features/onboarding/data/candidate_onboarding_repository_impl.dart';
import '../../features/onboarding/domain/candidate_onboarding_repository.dart';
import '../../features/presence/data/presence_repository_impl.dart';
import '../../features/presence/domain/presence_repository.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_interceptor.dart';
import '../network/dio_factory.dart';
import '../network/token_refresher.dart';
import '../storage/device_id_store.dart';
import '../storage/preferences_store.dart';
import '../storage/token_storage.dart';
import '../theme/theme_cubit.dart';
import '../../features/search/data/search_repository_impl.dart';
import '../../features/search/domain/search_models.dart';

final sl = GetIt.instance;

/// Dio without the auth interceptor: token endpoints and interceptor retries.
const authDioName = 'authDio';

/// Dio with the auth interceptor: every authenticated API call.
const apiDioName = 'apiDio';

void configureDependencies({AppConfig? config}) {
  final appConfig = config ?? AppConfig.fromEnvironment();

  sl
    ..registerSingleton<AppConfig>(appConfig)
    ..registerLazySingleton<FlutterSecureStorage>(() => const FlutterSecureStorage())
    ..registerLazySingleton<TokenStorage>(() => SecureTokenStorage(sl()))
    ..registerLazySingleton<DeviceIdStore>(() => SecureDeviceIdStore(sl()))
    ..registerLazySingleton<PreferencesStore>(() => SecurePreferencesStore(sl()))

    // Network
    ..registerLazySingleton<Dio>(() => createDio(sl()), instanceName: authDioName)
    ..registerLazySingleton<Dio>(
      () => createDio(sl())
        ..interceptors.add(
          AuthInterceptor(
            tokenStorage: sl(),
            // Resolved lazily: the repository itself depends on this Dio.
            refresher: () => sl<TokenRefresher>(),
            retryClient: sl(instanceName: authDioName),
          ),
        ),
      instanceName: apiDioName,
    )
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(
        sl(instanceName: apiDioName),
        // A 401 that survived refresh-and-retry ends the session everywhere.
        onSessionExpired: () => sl<AuthRepositoryImpl>().expireSession(),
      ),
    )

    // Auth
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => DioAuthRemoteDataSource(
        authClient: sl(instanceName: authDioName),
        apiClient: sl(instanceName: apiDioName),
      ),
    )
    ..registerLazySingleton<AuthLocalDataSource>(() => SecureAuthLocalDataSource(sl()))
    ..registerLazySingleton<AuthRepositoryImpl>(
      () => AuthRepositoryImpl(
        remote: sl(),
        local: sl(),
        tokenStorage: sl(),
        deviceIdStore: sl(),
        config: sl(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(() => sl<AuthRepositoryImpl>())
    ..registerLazySingleton<TokenRefresher>(() => sl<AuthRepositoryImpl>())
    ..registerFactory<AuthBloc>(() => AuthBloc(repository: sl()))
    ..registerFactory<ThemeCubit>(() => ThemeCubit(sl()))

    // Features
    ..registerLazySingleton<HomeRepository>(() => HomeRepositoryImpl(sl()))
    ..registerLazySingleton<AttendanceRepository>(() => AttendanceRepositoryImpl(sl(), sl()))
    ..registerLazySingleton<LeaveRepository>(() => LeaveRepositoryImpl(sl()))
    ..registerLazySingleton<NotificationsRepository>(() => NotificationsRepositoryImpl(sl()))
    ..registerLazySingleton<CandidateOnboardingRepository>(() => CandidateOnboardingRepositoryImpl(sl()))
    ..registerLazySingleton<SelfServiceRepository>(() => SelfServiceRepositoryImpl(sl()))
    ..registerLazySingleton<RecruitmentRepository>(() => RecruitmentRepositoryImpl(sl()))
    ..registerLazySingleton<InterviewsRepository>(() => InterviewsRepositoryImpl(sl()))
    ..registerLazySingleton<PresenceRepository>(() => PresenceRepositoryImpl(sl()))
    ..registerLazySingleton<AttendanceReports>(() => AttendanceReports(sl()))
    ..registerLazySingleton<SearchRepository>(() => SearchRepositoryImpl(sl()))

    // App gate: version / maintenance check and App lock
    ..registerLazySingleton<AppStatusService>(
      () => AppStatusService(
        sl(instanceName: authDioName),
        currentVersion: () async {
          try {
            return (await PackageInfo.fromPlatform()).version;
          } on Object {
            return '';
          }
        },
        defaultUpdateUrl: appConfig.updateUrl,
      ),
    )
    ..registerLazySingleton<AppLockService>(() => AppLockService(sl()));
}
