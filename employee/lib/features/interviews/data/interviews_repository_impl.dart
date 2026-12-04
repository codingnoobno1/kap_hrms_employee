import '../../../core/models/common_models.dart';
import '../../../core/network/api_client.dart';
import '../domain/interviews_repository.dart';

class InterviewsRepositoryImpl implements InterviewsRepository {
  InterviewsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<InterviewItem>> list({bool mineOnly = false, String? status}) async {
    final page = await _api.getPage(
      'api/mobile/v1/recruitment/interviews',
      InterviewItem.fromJson,
      query: {
        'pageSize': 50,
        if (mineOnly) 'assignedToMeOnly': true,
        'status': ?status,
      },
    );
    return page.items;
  }
}
