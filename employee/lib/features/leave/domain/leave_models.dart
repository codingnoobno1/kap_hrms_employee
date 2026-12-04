import 'package:equatable/equatable.dart';

import '../../../core/models/common_models.dart';

class LeaveBalance extends Equatable {
  const LeaveBalance({
    required this.typeCode,
    required this.typeName,
    this.policyId = '',
    this.year = 0,
    this.entitled = 0,
    this.accrued = 0,
    this.used = 0,
    this.pending = 0,
    this.available = 0,
    this.unit = 'days',
    this.tone = 'blue',
    this.emoji = '🗓️',
  });

  final String policyId;
  final String typeCode;
  final String typeName;
  final int year;
  final double entitled;
  final double accrued;
  final double used;
  final double pending;
  final double available;
  final String unit;
  final String tone;
  final String emoji;

  @override
  List<Object?> get props => [policyId, typeCode, typeName, year, entitled, accrued, used, pending, available, unit, tone, emoji];
}

class LeaveRequestItem extends Equatable {
  const LeaveRequestItem({
    required this.id,
    required this.typeCode,
    required this.status,
    this.typeName,
    this.from,
    this.to,
    this.days = 0,
    this.submittedAt,
    this.tone = 'blue',
    this.emoji = '🗓️',
  });

  final String id;
  final String typeCode;
  final String? typeName;
  final DateTime? from;
  final DateTime? to;
  final double days;
  final StatusInfo status;
  final DateTime? submittedAt;
  final String tone;
  final String emoji;

  String get displayName => (typeName == null || typeName!.isEmpty) ? typeCode : typeName!;

  /// Only requests still waiting on a decision can be withdrawn.
  bool get canWithdraw {
    final code = status.code.toLowerCase();
    return code.contains('pending') || code.contains('submitted') || code == 'draft';
  }

  LeaveRequestItem withStatus(StatusInfo next) => LeaveRequestItem(
        id: id,
        typeCode: typeCode,
        typeName: typeName,
        from: from,
        to: to,
        days: days,
        status: next,
        submittedAt: submittedAt,
        tone: tone,
        emoji: emoji,
      );

  @override
  List<Object?> get props => [id, typeCode, typeName, from, to, days, status, submittedAt, tone, emoji];
}

class LeaveOverview extends Equatable {
  const LeaveOverview({
    this.balances = const [],
    this.requests = const [],
    this.nextCursor,
    this.hasMore = false,
  });

  final List<LeaveBalance> balances;

  /// Newest first.
  final List<LeaveRequestItem> requests;
  final String? nextCursor;
  final bool hasMore;

  bool get isEmpty => balances.isEmpty && requests.isEmpty;

  LeaveOverview copyWith({List<LeaveRequestItem>? requests, String? nextCursor, bool? hasMore}) => LeaveOverview(
        balances: balances,
        requests: requests ?? this.requests,
        nextCursor: nextCursor ?? this.nextCursor,
        hasMore: hasMore ?? this.hasMore,
      );

  @override
  List<Object?> get props => [balances, requests, nextCursor, hasMore];
}

/// What the employee is asking for, before the server prices it.
class LeaveQuery extends Equatable {
  const LeaveQuery({
    required this.typeCode,
    required this.from,
    required this.to,
    this.firstDayHalf = false,
    this.lastDayHalf = false,
  });

  final String typeCode;
  final DateTime from;
  final DateTime to;
  final bool firstDayHalf;
  final bool lastDayHalf;

  @override
  List<Object?> get props => [typeCode, from, to, firstDayHalf, lastDayHalf];
}

/// The server's price for a [LeaveQuery], with the signed token the submit call requires.
class LeaveCalculation extends Equatable {
  const LeaveCalculation({
    required this.token,
    this.requestedDays = 0,
    this.chargeableDays = 0,
    this.balanceBefore = 0,
    this.balanceAfter = 0,
    this.excludedDates = const [],
    this.warnings = const [],
  });

  final String token;
  final double requestedDays;
  final double chargeableDays;
  final double balanceBefore;
  final double balanceAfter;
  final List<DateTime> excludedDates;
  final List<String> warnings;

  @override
  List<Object?> get props => [token, requestedDays, chargeableDays, balanceBefore, balanceAfter, excludedDates, warnings];
}
