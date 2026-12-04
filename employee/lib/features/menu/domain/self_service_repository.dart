import '../../../core/models/common_models.dart';
import 'self_service_models.dart';

abstract class SelfServiceRepository {
  /// `GET me/app-settings`
  Future<AppFeatures> getAppFeatures();

  /// `GET me/salary` — grade structure, used by Menu → Salary Details.
  Future<SalaryDetails> getSalary();

  /// Latest approved month from `GET payroll/payslips` then `GET payroll/payslips/{id}`.
  /// Used by Home → Salary Slip. Download is a separate ticket route and is not called.
  Future<PayslipSlip> getLatestPayslip();

  /// `GET me/bank-account`
  Future<BankAccount> getBankAccount();

  /// `GET me/onboarding`
  Future<Onboarding> getOnboarding();

  /// `GET profile` — email and phone, and which of them the caller may change.
  Future<OwnProfile> getOwnProfile();

  /// `PUT profile`. The server answers 501 until profile updates are switched on.
  Future<void> updateOwnProfile({String? phone, String? personalEmail});
}
