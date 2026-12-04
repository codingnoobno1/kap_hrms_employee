import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/error/error_reporter.dart';
import 'core/widgets/app_error_widget.dart';

void main() {
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      ErrorReporter.install();
      // A widget that throws while building shows a calm card instead of a red screen.
      ErrorWidget.builder = (details) => AppErrorWidget(details: details);
      configureDependencies();
      runApp(const KapsonHrApp());
    },
    (error, stack) => ErrorReporter.report(error, stack, context: 'zone'),
  );
}
