import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

class AttendancePunch extends Equatable {
  const AttendancePunch({required this.type, this.occurredAt, this.source = '', this.location});

  final String type;
  final DateTime? occurredAt;
  final String source;
  final String? location;

  bool get isIn => type.toLowerCase() == 'in';

  @override
  List<Object?> get props => [type, occurredAt, source, location];
}

/// One day of the caller's attendance (`AttendanceDayDto`).
class AttendanceDay extends Equatable {
  const AttendanceDay({
    required this.date,
    required this.status,
    this.badge,
    this.shiftCode,
    this.punches = const [],
    this.worked = Duration.zero,
    this.expected = Duration.zero,
    this.checkIn,
    this.checkOut,
    this.exceptions = const [],
  });

  final DateTime date;
  final StatusInfo status;

  /// The chip under the row: on-time, late, half-day, leave, absent, holiday, weekly-off.
  final StatusInfo? badge;
  final String? shiftCode;
  final List<AttendancePunch> punches;
  final Duration worked;
  final Duration expected;

  /// Time of day (since midnight, tenant local time).
  final Duration? checkIn;
  final Duration? checkOut;
  final List<String> exceptions;

  /// The status used for colour: the badge when there is one.
  StatusInfo get display => badge ?? status;

  @override
  List<Object?> get props => [date, status, badge, shiftCode, punches, worked, expected, checkIn, checkOut, exceptions];
}

/// One month's tiles and days.
class AttendanceMonth extends Equatable {
  const AttendanceMonth({
    required this.year,
    required this.month,
    required this.monthName,
    this.kpis = const [],
    this.workingDays = 0,
    this.days = const [],
  });

  final int year;
  final int month;
  final String monthName;
  final List<Kpi> kpis;
  final int workingDays;

  /// Newest first.
  final List<AttendanceDay> days;

  String get label => '$monthName $year';

  AttendanceDay? dayFor(DateTime date) {
    for (final day in days) {
      if (day.date.year == date.year && day.date.month == date.month && day.date.day == date.day) return day;
    }
    return null;
  }

  @override
  List<Object?> get props => [year, month, monthName, kpis, workingDays, days];
}

class PunchState extends Equatable {
  const PunchState({required this.state, this.lastPunch, this.nextAction, this.policySummary});

  /// e.g. `checked-in`, `checked-out`, `not-started`.
  final String state;
  final AttendancePunch? lastPunch;

  /// `in` or `out`; `null` when no punch is allowed now.
  final String? nextAction;
  final String? policySummary;

  @override
  List<Object?> get props => [state, lastPunch, nextAction, policySummary];
}

class PunchResult extends Equatable {
  const PunchResult({required this.state, this.warning, this.nextAction, this.acceptedAt});

  final String state;
  final String? warning;
  final String? nextAction;
  final DateTime? acceptedAt;

  @override
  List<Object?> get props => [state, warning, nextAction, acceptedAt];
}

/// What the Attendance tab shows.
class AttendanceOverview extends Equatable {
  const AttendanceOverview({
    required this.month,
    this.recent = const [],
    this.features = const AppFeatures(),
    this.punch,
  });

  final AttendanceMonth month;

  /// The last 30 days, newest first.
  final List<AttendanceDay> recent;
  final AppFeatures features;

  /// `null` when app punching is off or the state could not be read.
  final PunchState? punch;

  @override
  List<Object?> get props => [month, recent, features, punch];
}

// ---- Analytics -------------------------------------------------------------

enum AnalyticsPeriod {
  thisMonth('this-month', 'This Month'),
  last3Months('last-3-months', 'Last 3 Months'),
  last6Months('last-6-months', 'Last 6 Months'),
  thisYear('this-year', 'This Year');

  const AnalyticsPeriod(this.key, this.label);

  final String key;
  final String label;
}

class AnalyticsKpi extends Equatable {
  const AnalyticsKpi({
    required this.key,
    required this.label,
    required this.value,
    this.deltaText = '',
    this.direction = 'same',
    this.tone = 'neutral',
  });

  final String key;
  final String label;
  final String value;
  final String deltaText;
  final String direction;

  /// `good` / `bad`; the app picks the colour.
  final String tone;

  @override
  List<Object?> get props => [key, label, value, deltaText, direction, tone];
}

class AnalyticsBar extends Equatable {
  const AnalyticsBar({required this.label, required this.percent, this.present = 0, this.absent = 0, this.halfDays = 0});

  final String label;
  final double percent;
  final int present;
  final int absent;
  final int halfDays;

  @override
  List<Object?> get props => [label, percent, present, absent, halfDays];
}

class AnalyticsInsight extends Equatable {
  const AnalyticsInsight({required this.kind, required this.title, this.emoji = '', this.text = ''});

  final String kind;
  final String emoji;
  final String title;
  final String text;

  @override
  List<Object?> get props => [kind, emoji, title, text];
}

class AttendanceAnalytics extends Equatable {
  const AttendanceAnalytics({
    required this.periodLabel,
    this.from,
    this.to,
    this.comparisonLabel = '',
    this.kpis = const [],
    this.months = const [],
    this.weeks = const [],
    this.insights = const [],
    this.workingDays = 0,
    this.present = 0,
    this.absent = 0,
    this.halfDays = 0,
    this.attendanceRate = 0,
    this.targetPercent = 85,
  });

  final String periodLabel;
  final DateTime? from;
  final DateTime? to;
  final String comparisonLabel;
  final List<AnalyticsKpi> kpis;
  final List<AnalyticsBar> months;
  final List<AnalyticsBar> weeks;
  final List<AnalyticsInsight> insights;
  final int workingDays;
  final int present;
  final int absent;
  final int halfDays;
  final double attendanceRate;
  final int targetPercent;

  bool get isEmpty => kpis.isEmpty && months.isEmpty && weeks.isEmpty && workingDays == 0;

  @override
  List<Object?> get props => [
        periodLabel, from, to, comparisonLabel, kpis, months, weeks, insights,
        workingDays, present, absent, halfDays, attendanceRate, targetPercent,
      ];
}

/// A month's attendance report file (`AttendanceReportFileDto`).
class AttendanceReportFile extends Equatable {
  const AttendanceReportFile({required this.fileName, required this.contentType, required this.bytes});

  final String fileName;
  final String contentType;
  final Uint8List bytes;

  @override
  List<Object?> get props => [fileName, contentType, bytes];
}

/// The result of emailing a report (`AttendanceReportEmailDto`).
class AttendanceReportEmail extends Equatable {
  const AttendanceReportEmail({required this.sent, this.sentTo, this.failure});

  final bool sent;
  final String? sentTo;
  final String? failure;

  @override
  List<Object?> get props => [sent, sentTo, failure];
}
