import '../../../core/json/json_reader.dart';
import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/home_models.dart';
import '../domain/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<HomeSummary> getSummary() async {
    final json = await _api.getObject('api/mobile/v1/me/summary');
    return HomeSummary(
      identity: parseIdentity(json.object('identity')),
      kpis: json.objects('kpis').map(Kpi.fromJson).toList(),
    );
  }

  @override
  Future<InterviewSchedule> getMyInterviews() async {
    final json = await _api.getObject('api/mobile/v1/me/interviews');
    return InterviewSchedule(
      isInterviewer: json.boolean('isInterviewer'),
      interviews: json.objects('interviews').map(InterviewItem.fromJson).toList(),
    );
  }

  static IdentityCard parseIdentity(JsonReader json) => IdentityCard(
        employeeId: json.string('employeeId'),
        employeeNumber: json.string('employeeNumber'),
        displayName: json.string('displayName'),
        jobTitle: json.stringOrNull('jobTitle'),
        department: json.stringOrNull('departmentName'),
        phone: json.stringOrNull('phone'),
        avatarUrl: json.stringOrNull('avatarUrl'),
      );
}
