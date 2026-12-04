import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/models/common_models.dart';
import '../../../home/domain/home_repository.dart';
import '../../domain/self_service_models.dart';
import '../../domain/self_service_repository.dart';

/// Which Menu rows HR has switched on.
class MenuCubit extends LoadCubit<AppFeatures> {
  MenuCubit(this._repository);

  final SelfServiceRepository _repository;

  @override
  Future<AppFeatures> fetch() => _repository.getAppFeatures();
}

class ProfileCubit extends LoadCubit<EmployeeProfile> {
  ProfileCubit(this._home, this._self);

  final HomeRepository _home;
  final SelfServiceRepository _self;

  @override
  Future<EmployeeProfile> fetch() async {
    final contact = optional(_self.getOwnProfile);
    final summary = await _home.getSummary();
    return EmployeeProfile(identity: summary.identity, contact: await contact);
  }
}

enum ProfileUpdateStatus { idle, submitting, submitted, notReady, failure }

final class ProfileUpdateState extends Equatable {
  const ProfileUpdateState({this.status = ProfileUpdateStatus.idle, this.message});

  final ProfileUpdateStatus status;
  final String? message;

  bool get isBusy => status == ProfileUpdateStatus.submitting;

  @override
  List<Object?> get props => [status, message];
}

/// Sends a phone or email change. The widget only collects the fields.
class ProfileUpdateCubit extends Cubit<ProfileUpdateState> {
  ProfileUpdateCubit(this._repository) : super(const ProfileUpdateState());

  final SelfServiceRepository _repository;

  Future<void> submit({required String phone, required String personalEmail}) async {
    if (state.isBusy) return;
    final email = personalEmail.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      emit(const ProfileUpdateState(status: ProfileUpdateStatus.failure, message: 'That email address does not look right.'));
      return;
    }

    emit(const ProfileUpdateState(status: ProfileUpdateStatus.submitting));
    try {
      await _repository.updateOwnProfile(phone: phone.trim(), personalEmail: email.isEmpty ? null : email);
      if (!isClosed) emit(const ProfileUpdateState(status: ProfileUpdateStatus.submitted));
    } on FeatureNotReadyException catch (error) {
      if (!isClosed) emit(ProfileUpdateState(status: ProfileUpdateStatus.notReady, message: error.message));
    } on AppException catch (error) {
      if (!isClosed) emit(ProfileUpdateState(status: ProfileUpdateStatus.failure, message: error.message));
    }
  }
}

class SalaryCubit extends LoadCubit<SalaryDetails> {
  SalaryCubit(this._repository);

  final SelfServiceRepository _repository;

  @override
  Future<SalaryDetails> fetch() => _repository.getSalary();
}

class PayslipCubit extends LoadCubit<PayslipSlip> {
  PayslipCubit(this._repository);

  final SelfServiceRepository _repository;

  @override
  Future<PayslipSlip> fetch() => _repository.getLatestPayslip();
}

class BankAccountCubit extends LoadCubit<BankAccount> {
  BankAccountCubit(this._repository);

  final SelfServiceRepository _repository;

  @override
  Future<BankAccount> fetch() => _repository.getBankAccount();
}

class OnboardingCubit extends LoadCubit<Onboarding> {
  OnboardingCubit(this._repository);

  final SelfServiceRepository _repository;

  @override
  Future<Onboarding> fetch() => _repository.getOnboarding();
}
