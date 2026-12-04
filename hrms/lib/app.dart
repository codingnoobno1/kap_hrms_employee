import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'core/widgets/launch_splash.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/notifications/presentation/cubit/notifications_cubit.dart';

class KapsonHrApp extends StatefulWidget {
  const KapsonHrApp({super.key});

  @override
  State<KapsonHrApp> createState() => _KapsonHrAppState();
}

class _KapsonHrAppState extends State<KapsonHrApp> {
  late final AuthBloc _authBloc = sl<AuthBloc>()..add(const AuthStarted());
  late final ThemeCubit _themeCubit = sl<ThemeCubit>()..restore();
  late final UnreadCountCubit _unreadCubit = UnreadCountCubit(sl());
  late final GoRouter _router = createRouter(_authBloc);

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _themeCubit.close();
    _unreadCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _authBloc),
          BlocProvider.value(value: _themeCubit),
          BlocProvider.value(value: _unreadCubit),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listenWhen: (a, b) => b.status == AuthStatus.unauthenticated && a.status != b.status,
          listener: (_, _) => _unreadCubit.set(0),
          child: BlocBuilder<ThemeCubit, ThemeSettings>(
            builder: (context, settings) => MaterialApp.router(
              title: 'HR Management',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(settings.preset),
              darkTheme: AppTheme.dark(settings.preset),
              themeMode: settings.mode,
              routerConfig: _router,
              builder: (context, child) => AppMediaQuery(
                child: LaunchSplash(child: child ?? const SizedBox()),
              ),
            ),
          ),
        ),
      );
}

/// Caps the system text scale at 1.5×; every screen is laid out to grow with text up to it.
class AppMediaQuery extends StatelessWidget {
  const AppMediaQuery({super.key, required this.child});

  static const maxTextScale = 1.5;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: maxTextScale)), child: child);
  }
}
