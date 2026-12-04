import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../menu/domain/self_service_models.dart';
import '../../../menu/domain/self_service_repository.dart';

/// Which home the phone opens. [ready] stays false until the checklist has been read,
/// so a joiner does not see salary and attendance for a moment.
class WorkPhase extends Equatable {
  const WorkPhase({this.ready = false, this.onboarding = const Onboarding()});

  final bool ready;
  final Onboarding onboarding;

  bool get isBoarding => ready && onboarding.isBoarding;

  @override
  List<Object?> get props => [ready, onboarding];
}

class WorkPhaseCubit extends Cubit<WorkPhase> {
  WorkPhaseCubit(this._repository, {Onboarding? initial})
      : super(WorkPhase(ready: initial != null, onboarding: initial ?? const Onboarding()));

  final SelfServiceRepository? _repository;

  Future<void> load() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      emit(WorkPhase(ready: true, onboarding: await repository.getOnboarding()));
    } on Object {
      // Keep the last known checklist. A failed refresh must not flip a joiner into the work home.
      if (!state.ready) emit(const WorkPhase(ready: true));
    }
  }

  void reset() => emit(const WorkPhase());
}

enum BoardingLens { overview, yours, withHr }

/// Which slice of the joining home is selected. The work home ignores it.
class BoardingLensCubit extends Cubit<BoardingLens> {
  BoardingLensCubit() : super(BoardingLens.overview);

  void show(BoardingLens lens) => emit(lens);
}
