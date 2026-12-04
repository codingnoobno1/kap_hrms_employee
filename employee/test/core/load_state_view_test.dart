import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/widgets/load_state_view.dart';

import '../helpers/pump.dart';

void main() {
  var refreshes = 0;

  Future<void> pump(WidgetTester tester, LoadState<List<String>> state) => pumpScreen(
        tester,
        Scaffold(
          body: LoadStateView<List<String>>(
            state: state,
            onRefresh: () async => refreshes++,
            isEmpty: (items) => items.isEmpty,
            builder: (context, items) => [for (final i in items) Text(i)],
          ),
        ),
      );

  setUp(() => refreshes = 0);

  testWidgets('offline with nothing loaded: offline message and a retry', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.failure, error: NetworkException()));
    expect(find.text("You're offline"), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(refreshes, 1);
  });

  testWidgets('501: a coming-soon state naming the module, with no retry', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.failure, error: FeatureNotReadyException('Payroll')));
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.textContaining('Payroll'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('403: no access, no retry', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.failure, error: AccessDeniedException('Ask HR.')));
    expect(find.text('No access'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a failed refresh keeps the data and adds a banner', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.failure, data: ['row'], error: NetworkException()));
    expect(find.text('row'), findsOneWidget);
    expect(find.textContaining('Showing what was loaded last'), findsOneWidget);
  });

  testWidgets('empty data shows the empty state', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.success, data: []));
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('pull to refresh calls onRefresh', (tester) async {
    await pump(tester, const LoadState(status: LoadStatus.success, data: ['row']));
    await tester.fling(find.text('row'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });
}
