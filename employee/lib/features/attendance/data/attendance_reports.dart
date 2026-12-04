import 'dart:convert';

import '../../../core/network/api_client.dart';
import '../domain/attendance_models.dart';

/// The Full Month screen's "Download report" and "Email report".
class AttendanceReports {
  AttendanceReports(this._api);

  final ApiClient _api;

  static String _month(int year, int month) => '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  Future<AttendanceReportFile> download(int year, int month) async {
    final json = await _api.getObject('api/mobile/v1/me/attendance/report', query: {'month': _month(year, month)});
    return AttendanceReportFile(
      fileName: json.string('fileName', 'attendance-${_month(year, month)}.pdf'),
      contentType: json.string('contentType', 'application/pdf'),
      bytes: base64Decode(json.string('base64Content')),
    );
  }

  Future<AttendanceReportEmail> email(int year, int month) async {
    final json = await _api.post('api/mobile/v1/me/attendance/report/email?month=${_month(year, month)}');
    return AttendanceReportEmail(
      sent: json.boolean('sent'),
      sentTo: json.stringOrNull('sentTo'),
      failure: json.stringOrNull('failure'),
    );
  }
}
