import '../../../core/bloc/load_cubit.dart';
import '../../../core/models/common_models.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../recruitment/domain/recruitment_repository.dart';

/// Interview Status: upcoming interviews first (soonest first), then past ones (latest first).
class InterviewsCubit extends LoadCubit<List<InterviewItem>> {
  InterviewsCubit(this._repository, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final RecruitmentRepository _repository;
  final DateTime Function() _now;

  @override
  Future<List<InterviewItem>> fetch() async => sortForSchedule(await _repository.getInterviews(), _now());

  static List<InterviewItem> sortForSchedule(List<InterviewItem> items, DateTime now) {
    final upcoming = items.where((i) => i.startsAt != null && !i.startsAt!.isBefore(now)).toList()
      ..sort((a, b) => a.startsAt!.compareTo(b.startsAt!));
    final past = items.where((i) => i.startsAt != null && i.startsAt!.isBefore(now)).toList()
      ..sort((a, b) => b.startsAt!.compareTo(a.startsAt!));
    final undated = items.where((i) => i.startsAt == null);
    return [...upcoming, ...past, ...undated];
  }
}

class InterviewDetailCubit extends LoadCubit<InterviewDetail> {
  InterviewDetailCubit(this._repository, this.interviewId);

  final RecruitmentRepository _repository;
  final String interviewId;

  @override
  Future<InterviewDetail> fetch() => _repository.getInterview(interviewId);
}
