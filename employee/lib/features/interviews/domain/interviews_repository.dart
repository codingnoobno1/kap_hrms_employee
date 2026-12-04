import '../../../core/models/common_models.dart';

enum InterviewFilter {
  all(null, 'All'),
  upcoming('Scheduled', 'Upcoming'),
  completed('Completed', 'Completed'),
  cancelled('Cancelled', 'Cancelled');

  const InterviewFilter(this.status, this.label);

  /// The server status filter; `null` for all.
  final String? status;
  final String label;
}

abstract class InterviewsRepository {
  /// `GET recruitment/interviews?pageSize=50&assignedToMeOnly=&status=`
  Future<List<InterviewItem>> list({bool mineOnly = false, String? status});
}
