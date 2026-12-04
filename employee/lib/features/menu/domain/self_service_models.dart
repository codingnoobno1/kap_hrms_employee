import 'package:equatable/equatable.dart';

import '../../home/domain/home_models.dart';

class SalaryLine extends Equatable {
  const SalaryLine({required this.name, required this.amount, this.note});

  final String name;
  final double amount;
  final String? note;

  @override
  List<Object?> get props => [name, amount, note];
}

/// One approved monthly payslip (`PayslipDetailDto`). Memory only, never stored.
class PayslipSlip extends Equatable {
  const PayslipSlip({
    this.hasSlip = false,
    this.id = '',
    this.period = '',
    this.netPay = 0,
    this.yearToDateGross = 0,
    this.yearToDateTax = 0,
    this.earnings = const [],
    this.deductions = const [],
  });

  final bool hasSlip;
  final String id;
  final String period;
  final double netPay;
  final double yearToDateGross;
  final double yearToDateTax;
  final List<SalaryLine> earnings;
  final List<SalaryLine> deductions;

  double get gross => earnings.fold<double>(0, (sum, line) => sum + line.amount);
  double get totalDeductions => deductions.fold<double>(0, (sum, line) => sum + line.amount);

  @override
  List<Object?> get props => [hasSlip, id, period, netPay, yearToDateGross, yearToDateTax, earnings, deductions];
}

/// The standard month for the caller's grade (`MySalaryDto`). Memory only, never stored.
class SalaryDetails extends Equatable {
  const SalaryDetails({
    this.isConfigured = false,
    this.gradeName,
    this.basicMonthly = 0,
    this.allowances = const [],
    this.grossMonthly = 0,
    this.deductions = const [],
    this.totalDeductionsMonthly = 0,
    this.netMonthly = 0,
    this.annualGross = 0,
    this.paymentFrequency = '',
    this.paymentMode = '',
    this.paymentSchedule = '',
  });

  final bool isConfigured;
  final String? gradeName;
  final double basicMonthly;
  final List<SalaryLine> allowances;
  final double grossMonthly;
  final List<SalaryLine> deductions;
  final double totalDeductionsMonthly;
  final double netMonthly;
  final double annualGross;
  final String paymentFrequency;
  final String paymentMode;
  final String paymentSchedule;

  @override
  List<Object?> get props => [
        isConfigured, gradeName, basicMonthly, allowances, grossMonthly, deductions,
        totalDeductionsMonthly, netMonthly, annualGross, paymentFrequency, paymentMode, paymentSchedule,
      ];
}

/// The salary bank account, masked by the server (`MyBankAccountDto`).
class BankAccount extends Equatable {
  const BankAccount({
    this.hasAccount = false,
    this.bankName,
    this.accountHolderName,
    this.maskedAccountNumber,
    this.ifsc,
    this.accountType,
    this.updatedAt,
  });

  final bool hasAccount;
  final String? bankName;
  final String? accountHolderName;
  final String? maskedAccountNumber;
  final String? ifsc;
  final String? accountType;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [hasAccount, bankName, accountHolderName, maskedAccountNumber, ifsc, accountType, updatedAt];
}

/// Identity card plus the contact fields from `GET profile`.
class EmployeeProfile extends Equatable {
  const EmployeeProfile({required this.identity, this.contact});

  final IdentityCard identity;
  final OwnProfile? contact;

  @override
  List<Object?> get props => [identity, contact];
}

/// The caller's own contact details (`OwnProfileDto`).
class OwnProfile extends Equatable {
  const OwnProfile({this.email, this.phone, this.canEditEmail = false, this.canEditPhone = false});

  final String? email;
  final String? phone;
  final bool canEditEmail;
  final bool canEditPhone;

  bool get canEdit => canEditEmail || canEditPhone;

  @override
  List<Object?> get props => [email, phone, canEditEmail, canEditPhone];
}

class OnboardingTask extends Equatable {
  const OnboardingTask({
    required this.title,
    this.instructions,
    this.owner = '',
    this.isRequired = false,
    this.status = '',
    this.tone = 'neutral',
  });

  final String title;
  final String? instructions;
  final String owner;
  final bool isRequired;
  final String status;
  final String tone;

  /// Candidate and employee tasks are yours. Anything owned by HR waits on the desk.
  bool get isMine => !owner.toLowerCase().contains('hr');

  @override
  List<Object?> get props => [title, instructions, owner, isRequired, status, tone];
}

class Onboarding extends Equatable {
  const Onboarding({
    this.hasOnboarding = false,
    this.onboarded = false,
    this.jobTitle,
    this.stage,
    this.joiningOn,
    this.completionPercent = 0,
    this.outstandingRequiredCount = 0,
    this.tasks = const [],
  });

  final bool hasOnboarding;

  /// Set by HR when they mark the person hired. This is the only switch into the work home.
  final bool onboarded;
  final String? jobTitle;
  final String? stage;
  final DateTime? joiningOn;
  final int completionPercent;
  final int outstandingRequiredCount;
  final List<OnboardingTask> tasks;

  /// Joining home. Stays on until HR sets [onboarded], even if every task looks finished.
  bool get isBoarding => hasOnboarding && !onboarded;

  @override
  List<Object?> get props =>
      [hasOnboarding, onboarded, jobTitle, stage, joiningOn, completionPercent, outstandingRequiredCount, tasks];
}
