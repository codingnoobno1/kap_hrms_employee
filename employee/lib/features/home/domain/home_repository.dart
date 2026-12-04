import 'home_models.dart';

abstract class HomeRepository {
  /// `GET api/mobile/v1/me/summary`
  Future<HomeSummary> getSummary();

  /// `GET api/mobile/v1/me/interviews`
  Future<InterviewSchedule> getMyInterviews();
}
