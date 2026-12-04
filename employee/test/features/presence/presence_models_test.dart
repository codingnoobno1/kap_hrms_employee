import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/json/json_reader.dart';
import 'package:kapson_hrms/features/presence/data/presence_repository_impl.dart';
import 'package:kapson_hrms/features/presence/domain/presence_models.dart';

void main() {
  test('GatePass reads the server row and its actions', () {
    final pass = GatePass.fromJson(JsonReader({
      'id': '7',
      'displayName': 'Neha Sharma',
      'passType': 'DayPass',
      'fromDate': '2026-11-03',
      'toDate': '2026-11-03',
      'fromTime': '15:00:00',
      'toTime': '17:30:00',
      'purpose': 'Bank visit',
      'status': {'code': 'Approved', 'name': 'Approved', 'tone': 'success'},
      'actions': [
        {'action': 'approve', 'isAllowed': false},
        {'action': 'withdraw', 'isAllowed': true},
      ],
    }));

    expect(pass.isMultiDay, isFalse);
    expect(pass.fromTime, const Duration(hours: 15));
    expect(pass.toTime, const Duration(hours: 17, minutes: 30));
    expect(pass.canWithdraw, isTrue);
    expect(pass.canShowCredential, isTrue);
  });

  test('a pending pass has no gate code yet', () {
    final pass = GatePass.fromJson(JsonReader({
      'id': '8',
      'passType': 'MultiDayPass',
      'status': {'code': 'Pending', 'name': 'Pending'},
      'actions': [
        {'action': 'withdraw', 'isAllowed': false},
      ],
    }));
    expect(pass.isMultiDay, isTrue);
    expect(pass.canShowCredential, isFalse);
    expect(pass.canWithdraw, isFalse);
  });

  test('Movement from the live movement/me shape', () {
    final m = Movement.fromJson(JsonReader({
      'id': '1',
      'kind': 'Personal',
      'workDate': '2026-10-25',
      'goingOutUtc': '2026-10-25T16:39:28.4927997+00:00',
      'expectedReturnUtc': '2026-10-25T17:54:28.4927997+00:00',
      'actualReturnUtc': null,
      'detail': 'Doctor Appointment',
      'state': 'Open',
      'isOverdue': true,
      'minutesOut': 75,
    }));
    expect(m.isOpen, isTrue);
    expect(m.isOverdue, isTrue);
    expect(m.goingOut, isNotNull);
  });

  test('AttendanceCorrection from the live corrections shape', () {
    final c = AttendanceCorrection.fromJson(JsonReader({
      'id': '2',
      'date': '2026-10-23',
      'originalPunches': [
        {'id': '1', 'type': 'In', 'occurredUtc': '2026-10-23T09:01:00+00:00', 'source': 'Device'},
      ],
      'requestedPunches': [
        {'id': '0', 'type': 'In', 'occurredUtc': '2026-10-23T09:01:00+00:00'},
        {'id': '0', 'type': 'Out', 'occurredUtc': '2026-10-23T18:10:00+00:00'},
      ],
      'reason': 'Forgot to punch out',
      'status': {'code': 'Pending', 'name': 'Pending', 'tone': 'pending'},
    }));
    expect(c.date, DateTime(2026, 10, 23));
    expect(c.requestedPunches, hasLength(2));
    expect(c.canWithdraw, isTrue);
  });

  test('ApprovalRights follows the server permission names', () {
    const granted = {'TEAM.LEAVE.APPROVE', 'GATEPASS.APPROVE'};
    final rights = ApprovalRights.fromPermissions(granted.contains);
    expect(rights.leave, isTrue);
    expect(rights.passes, isTrue);
    expect(rights.corrections, isFalse);
    expect(rights.onDuty, isFalse);
    expect(ApprovalRights.fromPermissions((_) => false).any, isFalse);
  });

  test('dates and times go out in .NET DateOnly / TimeOnly form', () {
    expect(PresenceRepositoryImpl.isoDate(DateTime(2026, 3, 7)), '2026-03-07');
    expect(PresenceRepositoryImpl.isoTime(const Duration(hours: 9, minutes: 5)), '09:05:00');
  });
}
