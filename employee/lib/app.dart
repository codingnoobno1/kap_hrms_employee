import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'core/widgets/launch_splash.dart';
import 'features/app_gate/presentation/app_gate.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/home/presentation/cubit/work_phase_cubit.dart';
import 'features/menu/domain/self_service_repository.dart';
import 'features/notifications/presentation/cubit/notifications_cubit.dart';

class KapsonApp extends StatefulWidget {
  const KapsonApp({super.key});

  @override
  State<KapsonApp> createState() => _KapsonAppState();
}

class _KapsonAppState extends State<KapsonApp> {
  late final AuthBloc _authBloc = sl<AuthBloc>()..add(const AuthStarted());
  late final ThemeCubit _themeCubit = sl<ThemeCubit>()..restore();
  late final UnreadCountCubit _unreadCubit = UnreadCountCubit(sl());
  late final WorkPhaseCubit _phaseCubit = WorkPhaseCubit(sl<SelfServiceRepository>());
  late final GoRouter _router = createRouter(_authBloc);

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _themeCubit.close();
    _unreadCubit.close();
    _phaseCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _authBloc),
          BlocProvider.value(value: _themeCubit),
          BlocProvider.value(value: _unreadCubit),
          BlocProvider.value(value: _phaseCubit),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listenWhen: (a, b) => a.status != b.status,
          listener: (_, state) {
            if (state.status == AuthStatus.unauthenticated) {
              _unreadCubit.set(0);
              _phaseCubit.reset();
            } else if (state.status == AuthStatus.authenticated) {
              if (!(state.session?.isCandidate ?? false)) {
                _phaseCubit.load();
              }
            }
          },
          child: BlocBuilder<ThemeCubit, ThemeSettings>(
            builder: (context, settings) => MaterialApp.router(
              title: 'Kapsons HRMS',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(settings.preset),
              darkTheme: AppTheme.dark(settings.preset),
              themeMode: settings.mode,
              routerConfig: _router,
              builder: (context, child) => AppMediaQuery(
                child: LaunchSplash(
                  child: AppGate(statusService: sl(), lockService: sl(), child: child ?? const SizedBox()),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Caps the system text scale at 1.5×. Every screen is laid out to grow with text up to
/// that point; beyond it the bottom bar and tiles stop being usable on a 360-wide phone.
class AppMediaQuery extends StatelessWidget {
  const AppMediaQuery({super.key, required this.child});

  static const maxTextScale = 1.5;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: maxTextScale)),
      child: child,
    );
  }
}
