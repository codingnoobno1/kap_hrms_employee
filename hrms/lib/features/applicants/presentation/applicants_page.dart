import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../recruitment/domain/recruitment_models.dart';
import '../../shell/hr_header.dart';
import 'applicant_list.dart';
import 'applicants_cubits.dart';

/// A full-screen applicant list, opened from the drawer (Stalled / Rejected Applicants) or
/// from the header's search button.
class ApplicantsPage extends StatelessWidget {
  const ApplicantsPage({super.key, this.filter = ApplicantFilter.all, this.title = 'Applicants', this.searchFocus = false});

  final ApplicantFilter filter;
  final String title;
  final bool searchFocus;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ApplicantsCubit(sl())..load()),
          BlocProvider(create: (_) => ApplicantQueryCubit(filter)),
        ],
        child: Scaffold(
          appBar: const HrHeader(),
          body: ApplicantList(title: title, autofocus: searchFocus),
        ),
      );
}
