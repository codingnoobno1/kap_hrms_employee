import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

/// The identity card at the top of Home (`EmployeeIdentityCardDto`).
class IdentityCard extends Equatable {
  const IdentityCard({
    required this.employeeId,
    required this.employeeNumber,
    required this.displayName,
    this.jobTitle,
    this.department,
    this.phone,
    this.avatarUrl,
  });

  final String employeeId;
  final String employeeNumber;
  final String displayName;
  final String? jobTitle;
  final String? department;
  final String? phone;
  final String? avatarUrl;

  @override
  List<Object?> get props => [employeeId, employeeNumber, displayName, jobTitle, department, phone, avatarUrl];
}

class HomeSummary extends Equatable {
  const HomeSummary({required this.identity, this.kpis = const []});

  final IdentityCard identity;
  final List<Kpi> kpis;

  @override
  List<Object?> get props => [identity, kpis];
}

class InterviewSchedule extends Equatable {
  const InterviewSchedule({this.isInterviewer = false, this.interviews = const []});

  final bool isInterviewer;
  final List<InterviewItem> interviews;

  bool get isVisible => isInterviewer || interviews.isNotEmpty;

  @override
  List<Object?> get props => [isInterviewer, interviews];
}

class HomeData extends Equatable {
  const HomeData({required this.summary, this.schedule});

  final HomeSummary summary;

  /// `null` when the schedule could not be loaded; Home still renders without it.
  final InterviewSchedule? schedule;

  /// Tiles whose module exists. Home itself shows every tile, the unavailable ones greyed
  /// with their reason (EW-035).
  List<Kpi> get tiles => summary.kpis.where((kpi) => kpi.isAvailable).toList();

  @override
  List<Object?> get props => [summary, schedule];
}
