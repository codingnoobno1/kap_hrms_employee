import '../../../core/bloc/load_cubit.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../recruitment/domain/recruitment_repository.dart';

/// Home: the dashboard (required) and applicants per job title (optional).
class DashboardCubit extends LoadCubit<DashboardData> {
  DashboardCubit(this._repository);

  final RecruitmentRepository _repository;

  @override
  Future<DashboardData> fetch() async {
    final applications = optional(_repository.getApplications);
    final dashboard = await _repository.getDashboard();
    final apps = await applications;
    return DashboardData(dashboard: dashboard, byJobTitle: apps == null ? null : countByJobTitle(apps));
  }

  /// Applicants per job title, largest first. Counts the first page the server returns.
  static List<CountRow> countByJobTitle(List<ApplicationItem> applications) {
    final counts = <String, int>{};
    for (final a in applications) {
      final title = a.jobTitle.trim().isEmpty ? 'Untitled' : a.jobTitle.trim();
      counts[title] = (counts[title] ?? 0) + 1;
    }
    return [for (final e in counts.entries) CountRow(e.key, e.value)]..sort((a, b) => b.count.compareTo(a.count));
  }
}
