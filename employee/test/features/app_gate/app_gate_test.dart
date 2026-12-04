import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/models/common_models.dart';
import 'package:kapson_hrms/core/widgets/kpi_tile.dart';
import 'package:kapson_hrms/core/widgets/state_views.dart';
import 'package:kapson_hrms/features/app_gate/data/app_status_service.dart';
import 'package:kapson_hrms/features/app_gate/domain/app_status.dart';
import 'package:kapson_hrms/features/attendance/domain/attendance_models.dart';
import 'package:kapson_hrms/features/attendance/presentation/widgets/day_detail_sheet.dart';

import '../../helpers/pump.dart';

void main() {
  group('compareVersions', () {
    test('compares numerically, part by part', () {
      expect(compareVersions('0.10.0', '0.9.3'), greaterThan(0));
      expect(compareVersions('0.1.0', '0.1.0+7'), 0);
      expect(compareVersions('1.0', '1.0.0'), 0);
      expect(compareVersions('0.1.0', '0.2.0'), lessThan(0));
    });
  });

  group('AppStatusService.fromMetadata', () {
    const url = 'http://gateway/apps/x';

    test('an up-to-date app is fine', () {
      expect(AppStatusService.fromMetadata({'data': {'minimumAppVersion': '0.1.0'}}, '0.1.0', url), const AppStatusOk());
    });

    test('an older app must update, to the server link when it gives one', () {
      expect(
        AppStatusService.fromMetadata({'data': {'minimumAppVersion': '0.2.0'}}, '0.1.0', url),
        const AppStatusUpdateRequired(currentVersion: '0.1.0', minimumVersion: '0.2.0', updateUrl: url),
      );
      final named = AppStatusService.fromMetadata(
        {'data': {'minimumAppVersion': '0.2.0', 'updateUrl': 'https://x/new'}}, '0.1.0', url) as AppStatusUpdateRequired;
      expect(named.updateUrl, 'https://x/new');
    });

    test('a maintenance message wins over everything', () {
      expect(
        AppStatusService.fromMetadata({'data': {'minimumAppVersion': '0.1.0', 'maintenanceMessage': 'Back at 6pm'}}, '0.1.0', url),
        const AppStatusMaintenance('Back at 6pm'),
      );
    });

    test('an unknown own version or odd payload never blocks', () {
      expect(AppStatusService.fromMetadata({'data': {'minimumAppVersion': '9.0.0'}}, '', url), const AppStatusOk());
      expect(AppStatusService.fromMetadata('nonsense', '0.1.0', url), const AppStatusOk());
    });
  });

  test('lastUpdatedText says the time today and the date otherwise', () {
    final now = DateTime(2026, 11, 4, 15);
    expect(lastUpdatedText(DateTime(2026, 11, 4, 10, 42), now: now), contains('Last updated'));
    expect(lastUpdatedText(DateTime(2026, 11, 4, 10, 42), now: now), isNot(contains('Nov')));
    expect(lastUpdatedText(DateTime(2026, 11, 3, 10, 42), now: now), contains('Nov'));
    expect(lastUpdatedText(null), 'Showing what was loaded last.');
  });

  testWidgets('an unavailable tile is greyed with a dash and the reason', (tester) async {
    await pumpScreen(
      tester,
      const Scaffold(
        body: KpiTile(label: 'Performance', value: '4.5', color: Colors.red, icon: Icons.star, unavailableReason: 'Not built yet'),
      ),
    );
    expect(find.text('—'), findsOneWidget);
    expect(find.text('4.5'), findsNothing);
    expect(find.text('Not built yet'), findsOneWidget);
  });

  group('Day detail', () {
    final day = AttendanceDay(
      date: DateTime(2026, 11, 2),
      status: const StatusInfo(code: 'present', name: 'Present', tone: 'success'),
      badge: const StatusInfo(code: 'late', name: 'Late', tone: 'warning'),
      checkIn: const Duration(hours: 9, minutes: 45),
      checkOut: const Duration(hours: 18, minutes: 15),
      worked: const Duration(hours: 8, minutes: 30),
      punches: [AttendancePunch(type: 'in', occurredAt: DateTime(2026, 11, 2, 9, 45), source: 'Device')],
      exceptions: const ['Late by 15 minutes'],
    );

    testWidgets('shows status, times, punches, exceptions and the correction button', (tester) async {
      await pumpScreen(tester, Scaffold(body: SingleChildScrollView(child: DayDetailView(date: day.date, day: day))));
      expect(find.text('Present'), findsOneWidget);
      expect(find.text('Late'), findsOneWidget);
      expect(find.text('Check-in'), findsOneWidget);
      expect(find.text('Punches'), findsOneWidget);
      expect(find.textContaining('Late by 15 minutes'), findsOneWidget);
      expect(find.text('Request a correction'), findsOneWidget);
    });

    testWidgets('an empty day says so, and a future day offers no correction', (tester) async {
      final future = DateTime.now().add(const Duration(days: 3));
      await pumpScreen(tester, Scaffold(body: DayDetailView(date: future)));
      expect(find.text('Nothing was recorded for this day.'), findsOneWidget);
      expect(find.text('Request a correction'), findsNothing);
    });

    testWidgets('corrections switched off hide the button', (tester) async {
      await pumpScreen(tester, Scaffold(body: SingleChildScrollView(child: DayDetailView(date: day.date, day: day, allowCorrection: false))));
      expect(find.text('Request a correction'), findsNothing);
    });
  });
}
