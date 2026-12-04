import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/notifications/data/notifications_repository_impl.dart';
import '../../features/notifications/domain/notifications_repository.dart';
import '../../features/recruitment/data/recruitment_repository_impl.dart';
import '../../features/recruitment/domain/recruitment_repository.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_interceptor.dart';
import '../network/dio_factory.dart';
import '../network/token_refresher.dart';
import '../storage/device_id_store.dart';
import '../storage/preferences_store.dart';
import '../storage/token_storage.dart';
import '../theme/theme_cubit.dart';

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
      () => DioAuthRemoteDataSource(authClient: sl(instanceName: authDioName), apiClient: sl(instanceName: apiDioName)),
    )
    ..registerLazySingleton<AuthLocalDataSource>(() => SecureAuthLocalDataSource(sl()))
    ..registerLazySingleton<AuthRepositoryImpl>(
      () => AuthRepositoryImpl(remote: sl(), local: sl(), tokenStorage: sl(), deviceIdStore: sl(), config: sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => sl<AuthRepositoryImpl>())
    ..registerLazySingleton<TokenRefresher>(() => sl<AuthRepositoryImpl>())
    ..registerFactory<AuthBloc>(() => AuthBloc(repository: sl()))
    ..registerFactory<ThemeCubit>(() => ThemeCubit(sl()))

    // Features
    ..registerLazySingleton<RecruitmentRepository>(() => RecruitmentRepositoryImpl(sl()))
    ..registerLazySingleton<NotificationsRepository>(() => NotificationsRepositoryImpl(sl()));
}
