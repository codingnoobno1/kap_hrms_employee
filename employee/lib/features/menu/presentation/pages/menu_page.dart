import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'package:flutter/material.dart';
import '../../../search/presentation/search_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/common_models.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_app_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../home/presentation/cubit/work_phase_cubit.dart';
import '../../../leave/presentation/pages/apply_leave_page.dart';
import '../../../leave/presentation/pages/leave_page.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../../presence/domain/presence_models.dart';
import '../../../presence/presentation/pages/approvals_page.dart';
import '../cubit/self_service_cubits.dart';
import 'self_service_pages.dart';

/// The Menu, laid out as in the Kapsons designs: emoji section headers and one card per
/// row. Rows HR switched off (`me/app-settings`) and approvals the caller cannot give are
/// left out; the server enforces both whatever the screen shows.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => MenuCubit(sl())..load(),
        child: const _MenuView(),
      );
}

class _MenuView extends StatelessWidget {
  const _MenuView();

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need your username and password to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthSignOutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthBloc bloc) => bloc.state.session);
    final isHr = session?.isHr ?? false;
    final boarding = !isHr && (maybeBloc<WorkPhaseCubit>(context, listen: true)?.state.isBoarding ?? false);
    final rights = ApprovalRights.fromPermissions((p) => session?.hasPermission(p) ?? false);

    return Scaffold(
      appBar: const BrandAppBar(title: 'Menu', actions: [SearchButton(), NotificationBell()]),
      body: BlocBuilder<MenuCubit, LoadState<AppFeatures>>(
        builder: (context, state) {
          // Until the switches load, rows HR controls stay hidden rather than flicker.
          final f = state.data ?? const AppFeatures();
          final loaded = state.data != null;
          return RefreshIndicator(
            onRefresh: context.read<MenuCubit>().refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xs, AppSpacing.page, AppSpacing.xxl),
              children: [
                const _Section('👤', 'My Profile'),
                _MenuRow(emoji: '👤', title: 'Employee Profile', subtitle: 'View complete profile information', onTap: () => ProfilePage.open(context)),
                if (boarding)
                  _MenuRow(
                    emoji: '👋',
                    title: 'Welcome guide',
                    subtitle: 'How hiring works until HR marks you hired',
                    onTap: () => context.push(Routes.joiningGuide),
                  ),
                if (f.showOnboarding || boarding)
                  _MenuRow(
                    emoji: '📋',
                    title: 'Employee Onboarding',
                    subtitle: boarding ? 'Complete your 9-step onboarding wizard' : 'View & update onboarding profile',
                    onTap: () => context.push(Routes.onboarding),
                  ),
                if (!boarding && f.showSalaryDetails)
                  _MenuRow(emoji: '💰', title: 'Salary Details', subtitle: 'View salary structure and components', onTap: () => SalaryPage.open(context)),
                if (!boarding && f.showBankDetails)
                  _MenuRow(emoji: '🏦', title: 'Bank Details', subtitle: 'View banking information', onTap: () => BankDetailsPage.open(context)),

                if (boarding)
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.md),
                    child: Text('Attendance, leave and pay open after HR marks you hired.'),
                  ),

                if (!boarding && isHr) ...[
                  const _Section('🗂️', 'Workspace'),
                  _MenuRow(emoji: '🏖️', title: 'Leave', subtitle: 'Balances and requests', onTap: () => context.go(Routes.leave)),
                  _MenuRow(emoji: '🕘', title: 'Attendance', subtitle: 'Punches and this month', onTap: () => context.go(Routes.attendance)),
                ],

                if (!boarding) ...[
                const _Section('📅', 'Leave Management'),
                _MenuRow(emoji: '✏️', title: 'Apply Leave', subtitle: 'Request a leave from work', onTap: () => ApplyLeavePage.open(context)),
                _MenuRow(emoji: '📄', title: 'Leave History', subtitle: 'View your leave records', onTap: () => LeaveHistorySheet.open(context)),
                if (rights.leave)
                  _MenuRow(
                    emoji: '⏳',
                    title: 'Leave Pending for Approval',
                    subtitle: 'Approve pending leave requests',
                    onTap: () => LeavePendingApprovalSheet.open(context),
                  ),

                const _Section('🚪', 'Gate Pass'),
                if (f.allowGatePassRequests || !loaded)
                  _MenuRow(emoji: '📝', title: 'Apply Gate Pass', subtitle: 'Request early exit/entry pass', onTap: () => context.push(Routes.applyGatePass)),
                _MenuRow(emoji: '🎫', title: 'Gate Pass History', subtitle: 'View your gate pass records', onTap: () => context.push(Routes.gatePasses)),
                _MenuRow(emoji: '🚶', title: 'Going Out', subtitle: 'Tell HR you are stepping out, and when you are back', onTap: () => context.push(Routes.goingOut)),
                if (rights.passes)
                  _MenuRow(
                    emoji: '🛂',
                    title: 'Gate Pass Pending for Approval',
                    subtitle: 'Approve pending gate pass requests',
                    onTap: () => context.push('${Routes.approvals}?tab=passes'),
                  ),

                const _Section('🔔', 'Miss Punch'),
                if (f.allowAttendanceCorrections || !loaded)
                  _MenuRow(emoji: '🔔', title: 'Apply Miss Punch', subtitle: 'Report missed check-in/out', onTap: () => context.push(Routes.requestCorrection)),
                _MenuRow(emoji: '📝', title: 'My Corrections', subtitle: 'Track your miss punch requests', onTap: () => context.push(Routes.corrections)),
                if (rights.corrections)
                  _MenuRow(
                    emoji: '✅',
                    title: 'Check Miss Punch Approval',
                    subtitle: 'View and approve miss punch requests',
                    onTap: () => context.push('${Routes.approvals}?tab=corrections'),
                  ),

                const _Section('📌', 'On Duty'),
                _MenuRow(emoji: '📌', title: 'Apply On Duty', subtitle: 'Request on-duty status', onTap: () => context.push(Routes.applyOnDuty)),
                _MenuRow(emoji: '📄', title: 'My On Duty Requests', subtitle: 'View and track your on duty requests', onTap: () => context.push(Routes.onDuty)),
                if (rights.onDuty)
                  _MenuRow(
                    emoji: '🎯',
                    title: 'Check On Duty Approval',
                    subtitle: 'View and approve on-duty requests',
                    onTap: () => context.push('${Routes.approvals}?tab=onDuty'),
                  ),

                const _Section('🕘', 'Attendance'),
                _MenuRow(emoji: '📆', title: 'Full Month Attendance', subtitle: 'Calendar of every day', onTap: () => context.push(Routes.fullMonth)),
                _MenuRow(emoji: '📊', title: 'Attendance Analytics', subtitle: 'Trends against your target', onTap: () => context.push(Routes.analytics)),
                ],

                const _Section('⚙️', 'Settings'),
                _MenuRow(emoji: '🔔', title: 'Notifications', subtitle: 'What has happened on your requests', onTap: () => context.push(Routes.notifications)),
                _MenuRow(emoji: '🎨', title: 'Appearance', subtitle: 'Theme and widget colours', onTap: () => context.push(Routes.themeSettings)),
                _MenuRow(emoji: '🔒', title: 'App Lock', subtitle: 'Fingerprint or face to open the app', onTap: () => context.push(Routes.securitySettings)),
                _MenuRow(emoji: '🔑', title: 'Change Password', subtitle: 'Set a new password', onTap: () => context.push(Routes.changePassword)),
                _MenuRow(
                  emoji: '🚪',
                  title: 'Sign out',
                  subtitle: 'End this session on this device',
                  danger: true,
                  onTap: () => _signOut(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.emoji, this.title);

  final String emoji;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        child: Text(
          '$emoji ${title.toUpperCase()}',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.palette.textSecondary,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

/// One Menu row: emoji tile, title, subtitle and chevron, in an outlined card.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.emoji, required this.title, required this.subtitle, required this.onTap, this.danger = false});

  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
                  child: Text(emoji, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: danger ? palette.danger : palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: palette.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
