import '../../../../core/bloc/load_cubit.dart';
import '../../domain/home_models.dart';
import '../../domain/home_repository.dart';

/// Home: the identity card and tiles (required) plus the interview schedule (optional —
/// its failure never blanks Home).
class HomeCubit extends LoadCubit<HomeData> {
  HomeCubit(this._repository);

  final HomeRepository _repository;

  @override
  Future<HomeData> fetch() async {
    final scheduleFuture = optional(_repository.getMyInterviews);
    final summary = await _repository.getSummary();
    return HomeData(summary: summary, schedule: await scheduleFuture);
  }
}
