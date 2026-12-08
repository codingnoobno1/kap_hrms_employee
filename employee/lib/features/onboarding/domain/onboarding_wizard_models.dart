import 'package:equatable/equatable.dart';

class OnboardingDocSlot {
  const OnboardingDocSlot({
    required this.categoryCode,
    required this.label,
    required this.subtitle,
    required this.emoji,
  });

  final String categoryCode;
  final String label;
  final String subtitle;
  final String emoji;
}

/// Step 7 slots matching reference `49-onboarding-step7-edudocs.png`.
const eduDocSlots = <OnboardingDocSlot>[
  OnboardingDocSlot(categoryCode: 'EDU_10TH', label: '10th Certificate', subtitle: 'PDF, JPG, PNG', emoji: '📋'),
  OnboardingDocSlot(categoryCode: 'EDU_12TH', label: '12th Certificate', subtitle: 'PDF, JPG, PNG', emoji: '📋'),
  OnboardingDocSlot(categoryCode: 'EDU_BACHELORS', label: "Bachelor's Degree", subtitle: 'PDF, JPG, PNG', emoji: '🎓'),
  OnboardingDocSlot(categoryCode: 'EDU_MASTERS', label: "Master's Degree", subtitle: 'PDF, JPG, PNG', emoji: '🎓'),
  OnboardingDocSlot(categoryCode: 'EDU_MBA', label: 'MBA Certificate', subtitle: 'PDF, JPG, PNG', emoji: '📚'),
  OnboardingDocSlot(categoryCode: 'EDU_OTHER', label: 'Other Certifications', subtitle: 'PDF, JPG, PNG', emoji: '📜'),
];

/// Step 8 slots matching reference `50-onboarding-step8-docs.png`.
const identityDocSlots = <OnboardingDocSlot>[
  OnboardingDocSlot(categoryCode: 'AADHAAR', label: 'Aadhar Card', subtitle: 'PDF, JPG, PNG', emoji: '🪪'),
  OnboardingDocSlot(categoryCode: 'PAN', label: 'Pan Card', subtitle: 'PDF, JPG, PNG', emoji: '💳'),
  OnboardingDocSlot(categoryCode: 'PASSPORT', label: 'Passport', subtitle: 'PDF, JPG, PNG', emoji: '🛂'),
  OnboardingDocSlot(categoryCode: 'DRIVING_LICENSE', label: 'Driving License', subtitle: 'PDF, JPG, PNG', emoji: '🚗'),
  OnboardingDocSlot(categoryCode: 'PASSPORT_PHOTO', label: 'Passport Photo', subtitle: 'JPG, PNG', emoji: '🖼️'),
  OnboardingDocSlot(categoryCode: 'BANK_STATEMENT', label: 'Bank Statement', subtitle: 'PDF, JPG, PNG', emoji: '🏦'),
];

class CandidateTaskDto extends Equatable {
  const CandidateTaskDto({
    required this.id,
    required this.code,
    required this.title,
    this.taskType = 'Form',
    this.ownerKind = 'Candidate',
    this.isRequired = true,
    this.status = 'Pending',
    this.documentFileName,
    this.formValues = const {},
  });

  final int id;
  final String code;
  final String title;
  final String taskType;
  final String ownerKind;
  final bool isRequired;
  final String status;
  final String? documentFileName;
  final Map<String, String> formValues;

  bool get isSubmitted =>
      status.toLowerCase() == 'submitted' || status.toLowerCase() == 'approved';

  @override
  List<Object?> get props => [id, code, title, taskType, ownerKind, isRequired, status, documentFileName, formValues];
}

class UploadedOnboardingDoc extends Equatable {
  const UploadedOnboardingDoc({
    required this.categoryCode,
    required this.fileName,
    this.sizeBytes = 0,
  });

  final String categoryCode;
  final String fileName;
  final int sizeBytes;

  @override
  List<Object?> get props => [categoryCode, fileName, sizeBytes];
}

class CandidateOnboardingData extends Equatable {
  const CandidateOnboardingData({
    this.onboardingId,
    this.candidateName = '',
    this.email = '',
    this.jobTitle = '',
    this.stage = 'InProgress',
    this.joiningOn,
    this.completionPercent = 0,
    this.tasks = const [],
    this.documents = const [],
  });

  final int? onboardingId;
  final String candidateName;
  final String email;
  final String jobTitle;
  final String stage;
  final DateTime? joiningOn;
  final int completionPercent;
  final List<CandidateTaskDto> tasks;
  final List<UploadedOnboardingDoc> documents;

  CandidateTaskDto? taskByCode(String code) {
    final upper = code.toUpperCase();
    for (final t in tasks) {
      if (t.code.toUpperCase() == upper) return t;
    }
    return null;
  }

  Map<String, String> valuesFor(String code) => taskByCode(code)?.formValues ?? const {};

  String? uploadedFileName(String categoryCode) {
    final upper = categoryCode.toUpperCase();
    for (final d in documents) {
      if (d.categoryCode.toUpperCase() == upper) return d.fileName;
    }
    final task = taskByCode(categoryCode);
    if (task != null && (task.documentFileName?.isNotEmpty ?? false)) {
      return task.documentFileName;
    }
    return null;
  }

  @override
  List<Object?> get props => [
        onboardingId,
        candidateName,
        email,
        jobTitle,
        stage,
        joiningOn,
        completionPercent,
        tasks,
        documents,
      ];
}
