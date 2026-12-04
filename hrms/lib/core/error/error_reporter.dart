import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The one place uncaught and unexpected errors go. Swap the body for Crashlytics/Sentry.
abstract final class ErrorReporter {
  static void report(Object error, StackTrace? stack, {String? context}) {
    developer.log(
      context == null ? 'Unhandled error' : 'Error in $context',
      name: 'kapson',
      error: error,
      stackTrace: stack,
      level: 1000,
    );
  }

  /// Installs the global handlers: framework errors, async errors outside the framework,
  /// and bloc errors. Call once before `runApp`.
  static void install() {
    FlutterError.onError = (details) {
      if (kDebugMode) FlutterError.presentError(details);
      report(details.exception, details.stack, context: details.library);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack, context: 'platform');
      return true;
    };

    Bloc.observer = _ReportingBlocObserver();
  }
}

class _ReportingBlocObserver extends BlocObserver {
  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    ErrorReporter.report(error, stackTrace, context: bloc.runtimeType.toString());
    super.onError(bloc, error, stackTrace);
  }
}
