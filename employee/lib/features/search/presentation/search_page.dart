import 'package:kapson_hrms/core/bloc/maybe_bloc.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/models/common_models.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/brand_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../home/presentation/cubit/work_phase_cubit.dart';
import '../../leave/presentation/pages/apply_leave_page.dart';
import '../../leave/presentation/pages/leave_page.dart';
import '../../menu/domain/self_service_repository.dart';
import '../../menu/presentation/pages/self_service_pages.dart';
import '../../presence/domain/presence_models.dart';
import '../../presence/presentation/pages/approvals_page.dart';
import '../domain/search_models.dart';

/// The magnifier beside the bell on every tab, as in the designs.
class SearchButton extends StatelessWidget {
  const SearchButton({super.key});

  @override
  Widget build(BuildContext context) => BadgeIconButton(
        icon: Icons.search_rounded,
        tooltip: 'Search',
        onPressed: () => context.push(Routes.search),
      );
}

/// Finds a screen of the app for everyone, and people, job openings and applicants from the
/// server for those allowed to see them.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.repository, this.features});

  /// For tests; the app uses the registered ones.
  final SearchRepository? repository;
  final SelfServiceRepository? features;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

/// A screen entry with what opening it does.
typedef _Screen = ({ScreenEntry entry, void Function(BuildContext) open});

class _SearchPageState extends State<SearchPage> {
  static const _debounce = Duration(milliseconds: 350);

  final _controller = TextEditingController();
  late final SearchRepository _repository = widget.repository ?? sl<SearchRepository>();
  Timer? _timer;
  int _sequence = 0;

  AppFeatures? _appFeatures;
  List<SearchGroup> _groups = const [];
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Rows HR switched off stay out of the results, as on the Menu.
    final features = widget.features ?? sl<SelfServiceRepository>();
    features.getAppFeatures().then((f) {
      if (mounted) setState(() => _appFeatures = f);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool get _canSearchServer {
    final session = context.read<AuthBloc>().state.session;
    if (session == null) return false;
    return session.hasPermission('EMPLOYEES.VIEW') ||
        session.hasPermission('RECRUITMENT.VIEW') ||
        session.hasPermission('RECRUITMENT.APPLICATIONS');
  }

  void _onChanged(String text) {
    _timer?.cancel();
    final query = text.trim();
    setState(() {
      _error = null;
      if (query.length < 2) {
        _groups = const [];
        _searching = false;
      }
    });
    if (query.length < 2 || !_canSearchServer) return;
    setState(() => _searching = true);
    _timer = Timer(_debounce, () => _runServerSearch(query));
  }

  Future<void> _runServerSearch(String query) async {
    final ticket = ++_sequence;
    try {
      final groups = await _repository.search(query);
      if (!mounted || ticket != _sequence) return;
      setState(() {
        _groups = groups;
        _searching = false;
      });
    } on AppException catch (e) {
      if (!mounted || ticket != _sequence) return;
      setState(() {
        _groups = const [];
        _searching = false;
        _error = e.message;
      });
    }
  }

  List<_Screen> _screens(BuildContext context) {
    final session = context.read<AuthBloc>().state.session;
    final isHr = session?.isHr ?? false;
    final boarding = !isHr && (maybeBloc<WorkPhaseCubit>(context)?.state.isBoarding ?? false);
    final rights = ApprovalRights.fromPermissions((p) => session?.hasPermission(p) ?? false);
    final f = _appFeatures;
    final loaded = f != null;

    _Screen push(String emoji, String title, String subtitle, String route, [List<String> keywords = const []]) => (
          entry: ScreenEntry(emoji: emoji, title: title, subtitle: subtitle, keywords: keywords),
          open: (c) => c.push(route),
        );
    _Screen go(String emoji, String title, String subtitle, String route, [List<String> keywords = const []]) => (
          entry: ScreenEntry(emoji: emoji, title: title, subtitle: subtitle, keywords: keywords),
          open: (c) => c.go(route),
        );
    _Screen sheet(String emoji, String title, String subtitle, Future<void> Function(BuildContext) opener,
            [List<String> keywords = const []]) =>
        (entry: ScreenEntry(emoji: emoji, title: title, subtitle: subtitle, keywords: keywords), open: opener);

    if (boarding) {
      return [
        go('🏠', 'Home', 'Your joining checklist', Routes.home, ['joining', 'onboarding']),
        push('👋', 'Welcome guide', 'How hiring works until HR marks you hired', Routes.joiningGuide, ['welcome', 'hiring', 'guide']),
        sheet('👤', 'Employee Profile', 'View complete profile information', ProfilePage.open, ['me', 'phone', 'email']),
        sheet('📋', 'Employee Onboarding', 'What you and HR still have to finish', OnboardingPage.open, ['joining', 'documents']),
        push('🔔', 'Notifications', 'What has happened on your requests', Routes.notifications, ['alerts']),
        push('🔑', 'Change Password', 'Set a new password', Routes.changePassword, ['password']),
      ];
    }

    return [
      go('🏠', 'Home', 'Your card and this month at a glance', Routes.home, ['dashboard', 'qr']),
      sheet('👤', 'Employee Profile', 'View complete profile information', ProfilePage.open, ['me', 'phone', 'email', 'manager']),
      if (f?.showOnboarding ?? false)
        sheet('📋', 'Employee Onboarding', 'View onboarding status', OnboardingPage.open, ['joining', 'documents']),
      if (f?.showSalaryDetails ?? false)
        sheet('💰', 'Salary Details', 'View salary structure and components', SalaryPage.open, ['pay', 'ctc', 'hra', 'grade']),
      if (f?.showSalaryDetails ?? false)
        push('🧾', 'Salary Slip', 'Latest approved monthly payslip', Routes.salarySlip, ['payslip', 'take home', 'earnings']),
      if (f?.showBankDetails ?? false)
        sheet('🏦', 'Bank Details', 'View banking information', BankDetailsPage.open, ['account', 'ifsc']),
      sheet('✏️', 'Apply Leave', 'Request a leave from work', ApplyLeavePage.open, ['holiday', 'off', 'vacation', 'sick', 'casual']),
      sheet('📄', 'Leave History', 'View your leave records', LeaveHistorySheet.open, ['leaves', 'past']),
      go('🏖️', 'Leave', 'Balances and requests', Routes.leave, ['balance']),
      go('🕘', 'Attendance', 'Punches and this month', Routes.attendance, ['present', 'absent', 'check in', 'punch']),
      push('📆', 'Full Month Attendance', 'Calendar of every day', Routes.fullMonth, ['calendar', 'report', 'download', 'email']),
      push('📊', 'Attendance Analytics', 'Trends against your target', Routes.analytics, ['chart', 'trend']),
      if (f?.allowGatePassRequests ?? !loaded)
        push('📝', 'Apply Gate Pass', 'Request early exit/entry pass', Routes.applyGatePass, ['exit', 'pass', 'early']),
      push('🎫', 'Gate Pass History', 'View your gate pass records', Routes.gatePasses, ['pass', 'qr', 'history']),
      push('🚶', 'Going Out', 'Tell HR you are stepping out, and when you are back', Routes.goingOut, ['out', 'back']),
      if (f?.allowAttendanceCorrections ?? !loaded)
        push('🔔', 'Apply Miss Punch', 'Report missed check-in/out', Routes.requestCorrection, ['missed', 'punch', 'miss punch', 'regularise']),
      push('📝', 'My Corrections', 'Track your miss punch requests', Routes.corrections, ['correction']),
      push('📌', 'Apply On Duty', 'Request on-duty status', Routes.applyOnDuty, ['od', 'field', 'travel']),
      push('📄', 'My On Duty Requests', 'View and track your on duty requests', Routes.onDuty, ['od']),
      if (rights.leave) sheet('⏳', 'Leave Pending for Approval', 'Approve pending leave requests', LeavePendingApprovalSheet.open, ['approve']),
      if (rights.passes) push('🛂', 'Gate Pass Pending for Approval', 'Approve pending gate pass requests', '${Routes.approvals}?tab=passes', ['approve', 'gate']),
      if (rights.corrections)
        push('✅', 'Check Miss Punch Approval', 'View and approve miss punch requests', '${Routes.approvals}?tab=corrections', ['approve', 'miss punch']),
      if (rights.onDuty) push('🎯', 'Check On Duty Approval', 'View and approve on-duty requests', '${Routes.approvals}?tab=onDuty', ['approve', 'od']),
      if (isHr) ...[
        go('💼', 'Manage', 'Jobs, applicants and hiring', Routes.manage, ['recruitment', 'jobs', 'hiring', 'applicants']),
        go('🗓️', 'Interviews', 'Interview status and schedule', Routes.interviews, ['schedule']),
      ],
      push('ℹ️', 'Company Information', 'Learn about KAPSONS', Routes.company, ['about', 'contact', 'website', 'values']),
      push('🔔', 'Notifications', 'What has happened on your requests', Routes.notifications, ['alerts']),
      push('🎨', 'Appearance', 'Theme and widget colours', Routes.themeSettings, ['theme', 'dark', 'colour', 'color']),
      push('🔒', 'App Lock', 'Fingerprint or face to open the app', Routes.securitySettings, ['biometric', 'fingerprint', 'face', 'lock', 'security']),
      push('🔑', 'Change Password', 'Set a new password', Routes.changePassword, ['password', 'security']),
    ];
  }

  void _openHit(SearchHit hit) {
    if (hit.type == 'job' || hit.type == 'applicant') {
      context.go(Routes.manage);
      return;
    }
    showAppSheet<void>(
      context,
      title: hit.title,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(child: Text(Fmt.initials(hit.title))),
          title: Text(hit.title),
          subtitle: hit.subtitle == null || hit.subtitle!.isEmpty ? null : Text(hit.subtitle!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final query = _controller.text.trim();
    final screens = query.isEmpty
        ? <_Screen>[]
        : (_screens(context).where((s) => s.entry.matches(query)).toList()
          ..sort((a, b) => a.entry.rank(query).compareTo(b.entry.rank(query))));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          decoration: InputDecoration(
            hintText: _canSearchServer ? 'Search screens, people, jobs' : 'Search screens',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
        bottom: _searching
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
            : null,
      ),
      body: query.isEmpty
          ? const EmptyStateView(
              icon: Icons.search_rounded,
              title: 'Search Kapsons',
              message: 'Type a screen such as "gate pass" or "salary".',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
              children: [
                if (screens.isNotEmpty) ...[
                  const _GroupHeader('Screens'),
                  for (final s in screens)
                    _ResultRow(
                      leading: Text(s.entry.emoji, style: const TextStyle(fontSize: 18)),
                      title: s.entry.title,
                      subtitle: s.entry.subtitle,
                      onTap: () => s.open(context),
                    ),
                ],
                for (final g in _groups) ...[
                  _GroupHeader(g.total > g.hits.length ? '${g.title} · ${g.hits.length} of ${g.total}' : g.title),
                  for (final hit in g.hits)
                    _ResultRow(
                      leading: Icon(
                        switch (hit.type) {
                          'job' => Icons.work_outline_rounded,
                          'applicant' => Icons.how_to_reg_outlined,
                          _ => Icons.person_outline_rounded,
                        },
                        color: palette.textPrimary,
                      ),
                      title: hit.title,
                      subtitle: hit.subtitle ?? '',
                      onTap: () => _openHit(hit),
                    ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: Text(_error!, style: TextStyle(color: palette.danger)),
                  ),
                if (screens.isEmpty && _groups.isEmpty && !_searching && _error == null)
                  EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No matches',
                    message: 'Nothing found for "$query".',
                  ),
              ],
            ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        child: Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.palette.textSecondary,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

/// Same card look as a Menu row.
class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.leading, required this.title, required this.subtitle, required this.onTap});

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
            padding: const EdgeInsets.all(AppSpacing.md),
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
                  child: leading,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: palette.textSecondary)),
                      ],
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
