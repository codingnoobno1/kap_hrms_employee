import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/widgets/hr_widgets.dart';
import '../notifications/presentation/cubit/notifications_cubit.dart';

/// [HrAppBar] wired to the app: search opens Applicants, the bell opens Notifications and
/// shows the unread count.
class HrHeader extends StatelessWidget implements PreferredSizeWidget {
  const HrHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => HrAppBar(
        unread: context.watch<UnreadCountCubit>().state,
        onSearch: () => context.push(Routes.applicantsSearch),
        onNotifications: () => context.push(Routes.notifications),
      );
}
