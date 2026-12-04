import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/models/common_models.dart';
import '../../domain/interviews_repository.dart';

/// Interview Status: a filterable list, optionally only the caller's own interviews.
class InterviewsCubit extends LoadCubit<List<InterviewItem>> {
  InterviewsCubit(this._repository);

  final InterviewsRepository _repository;

  InterviewFilter _filter = InterviewFilter.all;
  bool _mineOnly = false;

  InterviewFilter get filter => _filter;
  bool get mineOnly => _mineOnly;

  @override
  Future<List<InterviewItem>> fetch() async {
    final items = [...await _repository.list(mineOnly: _mineOnly, status: _filter.status)];
    // Soonest first; undated last.
    items.sort((a, b) {
      if (a.startsAt == null) return 1;
      if (b.startsAt == null) return -1;
      return a.startsAt!.compareTo(b.startsAt!);
    });
    return items;
  }

  Future<void> setFilter(InterviewFilter filter) async {
    if (filter == _filter) return;
    _filter = filter;
    await reload();
  }

  Future<void> setMineOnly(bool value) async {
    if (value == _mineOnly) return;
    _mineOnly = value;
    await reload();
  }
}
