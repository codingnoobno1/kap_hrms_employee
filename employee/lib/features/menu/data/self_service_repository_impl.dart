import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/self_service_models.dart';
import '../domain/self_service_repository.dart';

class SelfServiceRepositoryImpl implements SelfServiceRepository {
  SelfServiceRepositoryImpl(this._api);

  static const _base = 'api/mobile/v1/me';

  final ApiClient _api;

  @override
  Future<AppFeatures> getAppFeatures() async => AppFeatures.fromJson(await _api.getObject('$_base/app-settings'));

  @override
  Future<SalaryDetails> getSalary() async {
    final json = await _api.getObject('$_base/salary');
    return SalaryDetails(
      isConfigured: json.boolean('isConfigured'),
      gradeName: json.stringOrNull('gradeName') ?? json.stringOrNull('gradeCode'),
      basicMonthly: json.number('basicMonthly'),
      allowances: json.objects('allowances').map(_line).toList(),
      grossMonthly: json.number('grossMonthly'),
      deductions: json.objects('deductions').map(_line).toList(),
      totalDeductionsMonthly: json.number('totalDeductionsMonthly'),
      netMonthly: json.number('netMonthly'),
      annualGross: json.number('annualGross'),
      paymentFrequency: json.string('paymentFrequency'),
      paymentMode: json.string('paymentMode'),
      paymentSchedule: json.string('paymentSchedule'),
    );
  }

  @override
  Future<PayslipSlip> getLatestPayslip() async {
    final page = await _api.getPage(
      'api/mobile/v1/payroll/payslips',
      (json) => json.string('id'),
      query: {'pageSize': 1},
    );
    if (page.items.isEmpty || page.items.first.isEmpty) {
      return const PayslipSlip();
    }

    final json = await _api.getObject('api/mobile/v1/payroll/payslips/${Uri.encodeComponent(page.items.first)}');
    SalaryLine line(JsonReader row) => SalaryLine(
          name: row.string('name', row.string('code', 'Pay')),
          amount: _money(row, 'amount'),
        );

    return PayslipSlip(
      hasSlip: true,
      id: json.string('id'),
      period: json.string('period'),
      netPay: _money(json, 'netPay'),
      yearToDateGross: _money(json, 'yearToDateGross'),
      yearToDateTax: _money(json, 'yearToDateTax'),
      earnings: json.objects('earnings').map(line).toList(),
      deductions: json.objects('deductions').map(line).toList(),
    );
  }

  static double _money(JsonReader json, String key) {
    final nested = json.objectOrNull(key);
    if (nested != null && !nested.isEmpty) return nested.number('amount');
    return json.number(key);
  }

  @override
  Future<BankAccount> getBankAccount() async {
    final json = await _api.getObject('$_base/bank-account');
    return BankAccount(
      hasAccount: json.boolean('hasAccount'),
      bankName: json.stringOrNull('bankName'),
      accountHolderName: json.stringOrNull('accountHolderName'),
      maskedAccountNumber: json.stringOrNull('maskedAccountNumber'),
      ifsc: json.stringOrNull('ifsc'),
      accountType: json.stringOrNull('accountType'),
      updatedAt: json.dateTime('updatedUtc'),
    );
  }

  @override
  Future<Onboarding> getOnboarding() async {
    final json = await _api.getObject('$_base/onboarding');
    final hasOnboarding = json.boolean('hasOnboarding');
    final stage = json.stringOrNull('stage');
    return Onboarding(
      hasOnboarding: hasOnboarding,
      onboarded: json.has('onboarded') ? json.boolean('onboarded') : _onboardedWithoutFlag(hasOnboarding, stage),
      jobTitle: json.stringOrNull('jobTitle'),
      stage: stage,
      joiningOn: json.date('joiningOn'),
      completionPercent: json.integer('completionPercent').clamp(0, 100),
      outstandingRequiredCount: json.integer('outstandingRequiredCount'),
      tasks: json
          .objects('tasks')
          .map((t) => OnboardingTask(
                title: t.string('title', 'Task'),
                instructions: t.stringOrNull('instructions'),
                owner: t.string('owner'),
                isRequired: t.boolean('isRequired'),
                status: t.string('status'),
                tone: t.string('tone', 'neutral'),
              ))
          .toList(),
    );
  }

  @override
  Future<OwnProfile> getOwnProfile() async {
    final json = await _api.getObject('api/mobile/v1/profile');
    bool canEdit(String field) => json
        .objects('fieldAccess')
        .any((f) => f.string('field').toLowerCase() == field && f.boolean('canEdit'));
    return OwnProfile(
      email: json.stringOrNull('email'),
      phone: json.stringOrNull('phone'),
      canEditEmail: canEdit('email'),
      canEditPhone: canEdit('phone'),
    );
  }

  @override
  Future<void> updateOwnProfile({String? phone, String? personalEmail}) =>
      _api.put('api/mobile/v1/profile', body: {
        'phone': ?phone,
        'personalEmail': ?personalEmail,
      });

  static SalaryLine _line(JsonReader json) => SalaryLine(
        name: json.string('name', json.string('code')),
        amount: json.number('amount'),
        note: json.stringOrNull('note'),
      );
}

/// Older payloads omit [onboarded]. Hire was spelled as stage Completed or Hired.
bool _onboardedWithoutFlag(bool hasOnboarding, String? stage) {
  if (!hasOnboarding) return true;
  final name = (stage ?? '').trim().toLowerCase();
  return name == 'hired' || name == 'completed';
}
