import 'package:equatable/equatable.dart';

import '../json/json_reader.dart';

/// A server-computed tile (`KpiDto`). The app shows [value] as given; it never derives it.
class Kpi extends Equatable {
  const Kpi({
    required this.key,
    required this.title,
    required this.value,
    this.unit,
    this.tone = 'neutral',
    this.unavailableReason,
  });

  factory Kpi.fromJson(JsonReader json) => Kpi(
        key: json.string('key'),
        title: json.string('title'),
        value: json.string('value', '—'),
        unit: json.stringOrNull('unit'),
        tone: json.string('tone', 'neutral'),
        unavailableReason: json.stringOrNull('unavailableReason'),
      );

  final String key;
  final String title;
  final String value;
  final String? unit;
  final String tone;

  /// Set when the module behind the number does not exist yet.
  final String? unavailableReason;

  bool get isAvailable => unavailableReason == null || unavailableReason!.trim().isEmpty;

  @override
  List<Object?> get props => [key, title, value, unit, tone, unavailableReason];
}

/// A status with its display name and colour tone (`StatusDto`).
class StatusInfo extends Equatable {
  const StatusInfo({required this.code, required this.name, this.tone = 'neutral'});

  factory StatusInfo.fromJson(JsonReader json) {
    final code = json.string('code');
    return StatusInfo(
      code: code,
      name: json.string('name', code),
      tone: json.string('tone', 'neutral'),
    );
  }

  static const unknown = StatusInfo(code: '', name: 'Unknown');

  final String code;
  final String name;
  final String tone;

  bool isCode(String other) => code.toLowerCase() == other.toLowerCase();

  @override
  List<Object?> get props => [code, name, tone];
}

/// A person referenced from another record (`PersonReferenceDto`).
class PersonRef extends Equatable {
  const PersonRef({required this.id, required this.displayName, this.employeeNumber});

  factory PersonRef.fromJson(JsonReader json) => PersonRef(
        id: json.string('id'),
        displayName: json.string('displayName', 'Unknown'),
        employeeNumber: json.stringOrNull('employeeNumber'),
      );

  final String id;
  final String displayName;
  final String? employeeNumber;

  @override
  List<Object?> get props => [id, displayName, employeeNumber];
}

/// One interview (`InterviewListItemDto`), used on Home and Interview Status.
class InterviewItem extends Equatable {
  const InterviewItem({
    required this.id,
    required this.candidate,
    required this.jobTitle,
    required this.round,
    required this.startsAt,
    required this.durationMinutes,
    required this.mode,
    required this.status,
  });

  factory InterviewItem.fromJson(JsonReader json) => InterviewItem(
        id: json.string('id'),
        candidate: PersonRef.fromJson(json.object('candidate')),
        jobTitle: json.string('jobTitle'),
        round: json.string('round'),
        startsAt: json.dateTime('startsUtc'),
        durationMinutes: json.integer('durationMinutes'),
        mode: json.string('mode'),
        status: StatusInfo.fromJson(json.object('status')),
      );

  final String id;
  final PersonRef candidate;
  final String jobTitle;
  final String round;
  final DateTime? startsAt;
  final int durationMinutes;
  final String mode;
  final StatusInfo status;

  bool isPast(DateTime now) => startsAt != null && startsAt!.isBefore(now);

  @override
  List<Object?> get props => [id, candidate, jobTitle, round, startsAt, durationMinutes, mode, status];
}

/// What HR has switched on for the employee app (`EmployeeAppFeaturesDto`).
class AppFeatures extends Equatable {
  const AppFeatures({
    this.allowAppPunch = false,
    this.requireLocationForPunch = false,
    this.allowGatePassRequests = false,
    this.allowAttendanceCorrections = false,
    this.showSalaryDetails = false,
    this.showBankDetails = false,
    this.showOnboarding = false,
    this.allowProfileChangeRequests = false,
    this.attendanceTargetPercent = 85,
  });

  factory AppFeatures.fromJson(JsonReader json) => AppFeatures(
        allowAppPunch: json.boolean('allowAppPunch'),
        requireLocationForPunch: json.boolean('requireLocationForPunch'),
        allowGatePassRequests: json.boolean('allowGatePassRequests'),
        allowAttendanceCorrections: json.boolean('allowAttendanceCorrections'),
        showSalaryDetails: json.boolean('showSalaryDetails'),
        showBankDetails: json.boolean('showBankDetails'),
        showOnboarding: json.boolean('showOnboarding'),
        allowProfileChangeRequests: json.boolean('allowProfileChangeRequests'),
        attendanceTargetPercent: json.integer('attendanceTargetPercent', 85),
      );

  final bool allowAppPunch;
  final bool requireLocationForPunch;
  final bool allowGatePassRequests;
  final bool allowAttendanceCorrections;
  final bool showSalaryDetails;
  final bool showBankDetails;
  final bool showOnboarding;
  final bool allowProfileChangeRequests;
  final int attendanceTargetPercent;

  @override
  List<Object?> get props => [
        allowAppPunch,
        requireLocationForPunch,
        allowGatePassRequests,
        allowAttendanceCorrections,
        showSalaryDetails,
        showBankDetails,
        showOnboarding,
        allowProfileChangeRequests,
        attendanceTargetPercent,
      ];
}
