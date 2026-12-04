import 'package:equatable/equatable.dart';

import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';

/// Whether the server lets the caller take [action] on a row (`ActionAvailabilityDto`).
bool _allows(JsonReader json, String action) => json
    .objects('actions')
    .any((a) => a.string('action').toLowerCase() == action.toLowerCase() && a.boolean('isAllowed'));

bool _isPending(StatusInfo status) =>
    status.isCode('Pending') || status.isCode('Submitted') || status.isCode('PendingApproval');

/// A gate pass (`GatePassRowDto`).
class GatePass extends Equatable {
  const GatePass({
    required this.id,
    required this.displayName,
    required this.passType,
    required this.fromDate,
    required this.toDate,
    required this.purpose,
    required this.status,
    this.designation,
    this.department,
    this.fromTime,
    this.toTime,
    this.destination,
    this.decidedBy,
    this.decisionComment,
    this.canWithdraw = false,
    this.canShowCredential = false,
  });

  factory GatePass.fromJson(JsonReader json) {
    final status = StatusInfo.fromJson(json.object('status'));
    return GatePass(
      id: json.string('id'),
      displayName: json.string('displayName'),
      designation: json.stringOrNull('designation'),
      department: json.stringOrNull('departmentCode'),
      passType: json.string('passType', 'DayPass'),
      fromDate: json.date('fromDate'),
      toDate: json.date('toDate'),
      fromTime: json.timeOfDay('fromTime'),
      toTime: json.timeOfDay('toTime'),
      purpose: json.string('purpose'),
      destination: json.stringOrNull('destinationLabel'),
      status: status,
      decidedBy: json.stringOrNull('decidedByName'),
      decisionComment: json.stringOrNull('decisionComment'),
      canWithdraw: _allows(json, 'withdraw') || (json.list('actions').isEmpty && _isPending(status)),
      // The gate token exists only once a pass is approved.
      canShowCredential: status.isCode('Approved'),
    );
  }

  final String id;
  final String displayName;
  final String? designation;
  final String? department;

  /// `DayPass` or `MultiDayPass`.
  final String passType;
  final DateTime? fromDate;
  final DateTime? toDate;
  final Duration? fromTime;
  final Duration? toTime;
  final String purpose;
  final String? destination;
  final StatusInfo status;
  final String? decidedBy;
  final String? decisionComment;
  final bool canWithdraw;
  final bool canShowCredential;

  bool get isMultiDay => passType == 'MultiDayPass';
  String get typeLabel => isMultiDay ? 'Multi-day pass' : 'Day pass';

  @override
  List<Object?> get props => [id, status, canWithdraw, canShowCredential];
}

/// What the gate scans: the signed token issued when the pass was approved.
class GatePassCredential extends Equatable {
  const GatePassCredential({required this.passId, required this.token, this.validFrom, this.validTo});

  factory GatePassCredential.fromJson(JsonReader json) => GatePassCredential(
        passId: json.string('passId'),
        token: json.string('verificationToken'),
        validFrom: json.date('validFrom'),
        validTo: json.date('validTo'),
      );

  final String passId;
  final String token;
  final DateTime? validFrom;
  final DateTime? validTo;

  @override
  List<Object?> get props => [passId, token];
}

/// One "going out" record (`MovementRowDto`).
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.kind,
    required this.detail,
    required this.state,
    this.goingOut,
    this.expectedReturn,
    this.actualReturn,
    this.destination,
    this.isOverdue = false,
    this.minutesOut = 0,
  });

  factory Movement.fromJson(JsonReader json) => Movement(
        id: json.string('id'),
        kind: json.string('kind', 'Personal'),
        detail: json.string('detail'),
        state: json.string('state'),
        goingOut: json.dateTime('goingOutUtc'),
        expectedReturn: json.dateTime('expectedReturnUtc'),
        actualReturn: json.dateTime('actualReturnUtc'),
        destination: json.stringOrNull('destinationLabel'),
        isOverdue: json.boolean('isOverdue'),
        minutesOut: json.integer('minutesOut'),
      );

  final String id;

  /// `Personal` or `Official`.
  final String kind;
  final String detail;
  final String state;
  final DateTime? goingOut;
  final DateTime? expectedReturn;
  final DateTime? actualReturn;
  final String? destination;
  final bool isOverdue;
  final int minutesOut;

  /// Still out: no return recorded yet.
  bool get isOpen => actualReturn == null && state.toLowerCase() != 'closed' && state.toLowerCase() != 'returned';

  @override
  List<Object?> get props => [id, state, actualReturn, isOverdue];
}

/// A punch on an attendance correction.
class CorrectionPunch extends Equatable {
  const CorrectionPunch({required this.type, this.at});

  factory CorrectionPunch.fromJson(JsonReader json) =>
      CorrectionPunch(type: json.string('type'), at: json.dateTime('occurredUtc'));

  /// `In` or `Out`.
  final String type;
  final DateTime? at;

  @override
  List<Object?> get props => [type, at];
}

/// An attendance correction request (`AttendanceCorrectionDto`).
class AttendanceCorrection extends Equatable {
  const AttendanceCorrection({
    required this.id,
    required this.date,
    required this.reason,
    required this.status,
    this.originalPunches = const [],
    this.requestedPunches = const [],
    this.employeeName,
    this.rowVersion,
  });

  factory AttendanceCorrection.fromJson(JsonReader json) => AttendanceCorrection(
        id: json.string('id'),
        date: json.date('date'),
        reason: json.string('reason'),
        status: StatusInfo.fromJson(json.object('status')),
        originalPunches: json.objects('originalPunches').map(CorrectionPunch.fromJson).toList(),
        requestedPunches: json.objects('requestedPunches').map(CorrectionPunch.fromJson).toList(),
        employeeName: json.stringOrNull('employeeName'),
        rowVersion: json.stringOrNull('rowVersion'),
      );

  final String id;
  final DateTime? date;
  final String reason;
  final StatusInfo status;
  final List<CorrectionPunch> originalPunches;
  final List<CorrectionPunch> requestedPunches;
  final String? employeeName;
  final String? rowVersion;

  bool get canWithdraw => _isPending(status);

  @override
  List<Object?> get props => [id, status, rowVersion];
}

/// An on-duty request (`OnDutyRowDto`).
class OnDutyRequest extends Equatable {
  const OnDutyRequest({
    required this.id,
    required this.displayName,
    required this.purpose,
    required this.location,
    required this.reason,
    required this.status,
    this.fromDate,
    this.toDate,
    this.designation,
    this.decidedBy,
    this.decisionComment,
    this.canWithdraw = false,
  });

  factory OnDutyRequest.fromJson(JsonReader json) {
    final status = StatusInfo.fromJson(json.object('status'));
    return OnDutyRequest(
      id: json.string('id'),
      displayName: json.string('displayName'),
      designation: json.stringOrNull('designation'),
      purpose: json.string('purpose'),
      location: json.string('location'),
      reason: json.string('reason'),
      fromDate: json.date('fromDate'),
      toDate: json.date('toDate'),
      status: status,
      decidedBy: json.stringOrNull('decidedByName'),
      decisionComment: json.stringOrNull('decisionComment'),
      canWithdraw: _allows(json, 'withdraw') || (json.list('actions').isEmpty && _isPending(status)),
    );
  }

  final String id;
  final String displayName;
  final String? designation;
  final String purpose;
  final String location;
  final String reason;
  final DateTime? fromDate;
  final DateTime? toDate;
  final StatusInfo status;
  final String? decidedBy;
  final String? decisionComment;
  final bool canWithdraw;

  @override
  List<Object?> get props => [id, status, canWithdraw];
}

/// A leave request waiting for the caller's decision (`LeaveApprovalRowDto`).
class LeaveApproval extends Equatable {
  const LeaveApproval({
    required this.requestId,
    required this.displayName,
    required this.employeeNumber,
    required this.leaveType,
    required this.days,
    required this.reason,
    this.from,
    this.to,
    this.submittedAt,
    this.designation,
    this.department,
    this.waitingDays = 0,
    this.isOwn = false,
  });

  factory LeaveApproval.fromJson(JsonReader json) => LeaveApproval(
        requestId: json.string('requestId'),
        displayName: json.string('displayName'),
        employeeNumber: json.string('employeeNumber'),
        leaveType: json.stringOrNull('leaveTypeName') ?? json.string('leaveTypeCode'),
        days: json.number('days'),
        reason: json.string('reason'),
        from: json.date('from'),
        to: json.date('to'),
        submittedAt: json.dateTime('submittedUtc'),
        designation: json.stringOrNull('designation'),
        department: json.stringOrNull('departmentName') ?? json.stringOrNull('departmentCode'),
        waitingDays: json.integer('waitingDays'),
        isOwn: json.boolean('isOwn'),
      );

  final String requestId;
  final String displayName;
  final String employeeNumber;
  final String leaveType;
  final double days;
  final String reason;
  final DateTime? from;
  final DateTime? to;
  final DateTime? submittedAt;
  final String? designation;
  final String? department;
  final int waitingDays;

  /// The caller's own request: nobody decides their own leave.
  final bool isOwn;

  @override
  List<Object?> get props => [requestId];
}

/// What the caller may approve, from their permissions.
class ApprovalRights extends Equatable {
  const ApprovalRights({this.leave = false, this.passes = false, this.corrections = false, this.onDuty = false});

  factory ApprovalRights.fromPermissions(bool Function(String permission) has) => ApprovalRights(
        leave: has('LEAVE.APPROVE') || has('TEAM.LEAVE.APPROVE'),
        passes: has('GATEPASS.APPROVE'),
        corrections: has('ATTENDANCE.APPROVE'),
        onDuty: has('ONDUTY.APPROVE') || has('TEAM.ONDUTY.APPROVE'),
      );

  final bool leave;
  final bool passes;
  final bool corrections;
  final bool onDuty;

  bool get any => leave || passes || corrections || onDuty;

  @override
  List<Object?> get props => [leave, passes, corrections, onDuty];
}

/// Everything waiting for the caller's decision.
class ApprovalQueues extends Equatable {
  const ApprovalQueues({
    this.leave = const [],
    this.passes = const [],
    this.corrections = const [],
    this.onDuty = const [],
  });

  final List<LeaveApproval> leave;
  final List<GatePass> passes;
  final List<AttendanceCorrection> corrections;
  final List<OnDutyRequest> onDuty;

  int get total => leave.length + passes.length + corrections.length + onDuty.length;

  @override
  List<Object?> get props => [leave, passes, corrections, onDuty];
}

/// Reasons offered on an attendance correction, as in the MAUI app.
const correctionReasons = <(String, String)>[
  ('MISSED_PUNCH', 'Forgot to punch'),
  ('DEVICE_ISSUE', 'Device or app problem'),
  ('ON_DUTY', 'On official duty outside'),
  ('OTHER', 'Other'),
];
