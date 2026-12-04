import '../../../core/models/common_models.dart';
import 'attendance_models.dart';

abstract class AttendanceRepository {
  /// `GET me/kpis/attendance?month=` + `GET attendance/me?from=&to=` for that month.
  Future<AttendanceMonth> getMonth(int year, int month);

  /// `GET attendance/me?from=&to=`, newest first.
  Future<List<AttendanceDay>> getDays(DateTime from, DateTime to);

  /// `GET attendance/punch`
  Future<PunchState> getPunchState();

  /// `POST attendance/punch`. Reuse [clientEventId] when retrying the same tap.
  Future<PunchResult> punch({required String action, required String clientEventId});

  /// `GET me/app-settings`
  Future<AppFeatures> getAppFeatures();

  /// `GET me/attendance/analytics?period=`
  Future<AttendanceAnalytics> getAnalytics(AnalyticsPeriod period);

  /// `GET me/attendance/report?month=`
  Future<AttendanceReportFile> downloadReport(int year, int month);

  /// `POST me/attendance/report/email?month=`
  Future<AttendanceReportEmail> emailReport(int year, int month);
}
