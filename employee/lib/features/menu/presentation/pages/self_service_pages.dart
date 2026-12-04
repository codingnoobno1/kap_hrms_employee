import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../home/domain/home_models.dart';
import '../../domain/self_service_models.dart';
import '../cubit/self_service_cubits.dart';

/// Shared frame for the self-service screens. As a page it has an app bar; as a sheet
/// (how the Menu opens them, as in the designs) the sheet supplies the title and close.
class _DetailScaffold<C extends LoadCubit<T>, T> extends StatelessWidget {
  const _DetailScaffold({
    required this.title,
    required this.create,
    required this.builder,
    required this.asSheet,
    this.isEmpty,
    this.empty,
  });

  final String title;
  final C Function() create;
  final List<Widget> Function(BuildContext context, T data) builder;
  final bool asSheet;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    final body = BlocBuilder<C, LoadState<T>>(
      builder: (context, state) => LoadStateView<T>(
        state: state,
        onRefresh: context.read<C>().refresh,
        builder: builder,
        isEmpty: isEmpty,
        empty: empty,
        padding: asSheet
            ? const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl)
            : const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
      ),
    );
    return BlocProvider<C>(
      create: (_) => create()..load(),
      child: asSheet
          ? body
          : Scaffold(
              appBar: AppBar(title: Text(title)),
              body: SafeArea(top: false, child: body),
            ),
    );
  }
}

/// A label over its value, as on the designs' profile sheet.
class _StackedField extends StatelessWidget {
  const _StackedField(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text((value == null || value!.trim().isEmpty) ? '—' : value!, style: theme.textTheme.bodyMedium?.copyWith(color: context.palette.textSecondary)),
        ],
      ),
    );
  }
}

/// A muted panel holding [_StackedField]s or salary lines.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        decoration: BoxDecoration(color: context.palette.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.asSheet = false});

  final bool asSheet;

  static Future<void> open(BuildContext context) =>
      showAppSheet<void>(context, title: 'Employee Profile', child: const ProfilePage(asSheet: true));

  @override
  Widget build(BuildContext context) => _DetailScaffold<ProfileCubit, EmployeeProfile>(
        title: 'Employee Profile',
        asSheet: asSheet,
        create: () => ProfileCubit(sl(), sl()),
        builder: (context, profile) => [
          _ProfileHeader(identity: profile.identity),
          const SizedBox(height: AppSpacing.md),
          _Panel(
            children: [
              _StackedField('Employee ID', profile.identity.employeeNumber),
              _StackedField('Email', profile.contact?.email),
              _StackedField('Phone', profile.contact?.phone ?? profile.identity.phone),
              _StackedField('Job title', profile.identity.jobTitle),
              _StackedField('Department', profile.identity.department),
            ],
          ),
        ],
      );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.identity});

  final IdentityCard identity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Icon(Icons.person_outline_rounded, size: 36, color: palette.textSecondary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identity.displayName,
                  style: theme.textTheme.titleMedium?.copyWith(color: const Color(0xFFFFE27A), fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 2,
                  children: [
                    if ((identity.jobTitle ?? '').isNotEmpty)
                      Text(identity.jobTitle!, style: theme.textTheme.bodySmall?.copyWith(color: Colors.white)),
                    if ((identity.department ?? '').isNotEmpty)
                      Text('📍 ${identity.department}', style: theme.textTheme.bodySmall?.copyWith(color: Colors.white)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Shrinks rather than overflows on a narrow phone with large text.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topRight,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.sm - 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm - 4),
                  onTap: () => _UpdateProfileSheet.open(context, identity),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 5),
                    child: Text('Update Profile', style: theme.textTheme.labelSmall?.copyWith(color: palette.textPrimary)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Phone and email changes. The cubit submits; this widget only holds the text fields.
class _UpdateProfileSheet extends StatefulWidget {
  const _UpdateProfileSheet({required this.identity});

  final IdentityCard identity;

  static Future<void> open(BuildContext context, IdentityCard identity) => showAppSheet<void>(
        context,
        title: 'Update Profile',
        child: BlocProvider(
          create: (_) => ProfileUpdateCubit(sl()),
          child: _UpdateProfileSheet(identity: identity),
        ),
      );

  @override
  State<_UpdateProfileSheet> createState() => _UpdateProfileSheetState();
}

class _UpdateProfileSheetState extends State<_UpdateProfileSheet> {
  late final _phone = TextEditingController(text: widget.identity.phone ?? '');
  final _email = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ProfileUpdateCubit, ProfileUpdateState>(
        listenWhen: (previous, next) => previous.status != next.status,
        listener: (context, state) {
          if (state.status == ProfileUpdateStatus.submitted) {
            AppSnackbar.success(context, 'Request sent. HR will review your changes.');
            Navigator.of(context).pop();
          } else if (state.status == ProfileUpdateStatus.notReady) {
            AppSnackbar.error(context, state.message ?? 'Profile updates are coming soon.');
            Navigator.of(context).pop();
          }
        },
        builder: (context, state) => ListView(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom),
          children: [
            Text('Changes are sent to HR for approval.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone, enabled: !state.isBusy, maxLength: 32),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _email, label: 'Personal email', keyboardType: TextInputType.emailAddress, enabled: !state.isBusy, autocorrect: false),
            if (state.status == ProfileUpdateStatus.failure && state.message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(state.message!, style: TextStyle(color: context.palette.danger)),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: 'Submit request',
              loading: state.isBusy,
              onPressed: () => context.read<ProfileUpdateCubit>().submit(phone: _phone.text, personalEmail: _email.text),
            ),
          ],
        ),
      );
}

class SalaryPage extends StatelessWidget {
  const SalaryPage({super.key, this.asSheet = false});

  final bool asSheet;

  static Future<void> open(BuildContext context) =>
      showAppSheet<void>(context, title: 'Salary Details', child: const SalaryPage(asSheet: true));

  @override
  Widget build(BuildContext context) => _DetailScaffold<SalaryCubit, SalaryDetails>(
        title: 'Salary Details',
        asSheet: asSheet,
        create: () => SalaryCubit(sl()),
        isEmpty: (s) => !s.isConfigured,
        empty: const EmptyStateView(
          icon: Icons.payments_outlined,
          title: 'No salary structure yet',
          message: 'HR has not set up a salary grade for you.',
        ),
        builder: (context, s) {
          final palette = context.palette;
          final theme = Theme.of(context);
          final annual = s.annualGross > 0 ? s.annualGross : s.grossMonthly * 12;
          return [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.md),
              decoration: BoxDecoration(color: const Color(0xFF7ED67E), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Column(
                children: [
                  Text('Annual Salary', style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                  Text(Fmt.money(annual), style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                  Text('Per Month: ${Fmt.money(s.grossMonthly)}', style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Panel(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text('Salary Components (monthly)', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
              for (final line in [SalaryLine(name: 'Base Salary', amount: s.basicMonthly), ...s.allowances]) _SalaryRow(line.name, line.amount),
              _SalaryRow('Gross monthly', s.grossMonthly, emphasis: true),
              if (s.deductions.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
                  child: Text('Deductions', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                ),
                for (final line in s.deductions) _SalaryRow(line.name, line.amount),
                _SalaryRow('Net monthly', s.netMonthly, emphasis: true, last: true),
              ],
            ]),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border(left: BorderSide(color: palette.accent, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Payment Details', style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text('📅 Payment Frequency: ${_or(s.paymentFrequency)}', style: theme.textTheme.bodySmall),
                  Text('🏧 Payment Mode: ${_or(s.paymentMode)}', style: theme.textTheme.bodySmall),
                  Text('📆 Salary Date: ${_or(s.paymentSchedule)}', style: theme.textTheme.bodySmall),
                  if (s.gradeName != null) Text('🏷️ Grade: ${s.gradeName}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ];
        },
      );

  static String _or(String v) => v.isEmpty ? '—' : v;
}

class _SalaryRow extends StatelessWidget {
  const _SalaryRow(this.name, this.amount, {this.emphasis = false, this.last = false});

  final String name;
  final double amount;
  final bool emphasis;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasis ? theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700) : theme.textTheme.bodySmall;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: context.palette.border)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(name, style: style)),
          Text(Fmt.money(amount), style: style?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Home → Salary Slip. Reads the latest approved month, not the grade structure.
class SalarySlipPage extends StatelessWidget {
  const SalarySlipPage({super.key});

  @override
  Widget build(BuildContext context) => _DetailScaffold<PayslipCubit, PayslipSlip>(
        title: 'Salary Slip',
        asSheet: false,
        create: () => PayslipCubit(sl()),
        isEmpty: (s) => !s.hasSlip,
        empty: const EmptyStateView(
          icon: Icons.receipt_long_outlined,
          title: 'No payslip yet',
          message: 'A slip appears here after payroll for that month is approved.',
        ),
        builder: (context, s) {
          final theme = Theme.of(context);
          return [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.md),
              decoration: BoxDecoration(color: const Color(0xFF7ED67E), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Column(
                children: [
                  Text(s.period.isEmpty ? 'Current month' : s.period, style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                  Text(Fmt.money(s.netPay), style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                  Text('Take home', style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Panel(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text('Earnings', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
              for (final line in s.earnings) _SalaryRow(line.name, line.amount),
              _SalaryRow('Gross', s.gross, emphasis: true),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
                child: Text('Deductions', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
              for (final line in s.deductions) _SalaryRow(line.name, line.amount),
              _SalaryRow('Total deductions', s.totalDeductions, emphasis: true, last: true),
            ]),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Year to date gross ${Fmt.money(s.yearToDateGross)} · tax ${Fmt.money(s.yearToDateTax)}',
              style: theme.textTheme.bodySmall,
            ),
          ];
        },
      );
}

class BankDetailsPage extends StatelessWidget {
  const BankDetailsPage({super.key, this.asSheet = false});

  final bool asSheet;

  static Future<void> open(BuildContext context) =>
      showAppSheet<void>(context, title: 'Bank Details', child: const BankDetailsPage(asSheet: true));

  @override
  Widget build(BuildContext context) => _DetailScaffold<BankAccountCubit, BankAccount>(
        title: 'Bank Details',
        asSheet: asSheet,
        create: () => BankAccountCubit(sl()),
        isEmpty: (b) => !b.hasAccount,
        empty: const EmptyStateView(
          icon: Icons.account_balance_outlined,
          title: 'No bank account on file',
          message: 'Ask HR to add the account your salary should be paid into.',
        ),
        builder: (context, b) => [
          _Panel(children: [
            _StackedField('Bank', b.bankName),
            _StackedField('Account holder', b.accountHolderName),
            _StackedField('Account number', b.maskedAccountNumber),
            _StackedField('IFSC', b.ifsc),
            _StackedField('Account type', b.accountType),
            _StackedField('Last updated', b.updatedAt == null ? null : Fmt.date(b.updatedAt)),
          ]),
          const SizedBox(height: AppSpacing.md),
          Text(
            'The account number is masked by the server. To change it, ask HR.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, this.asSheet = false});

  final bool asSheet;

  static Future<void> open(BuildContext context) =>
      showAppSheet<void>(context, title: 'Employee Onboarding', child: const OnboardingPage(asSheet: true));

  @override
  Widget build(BuildContext context) => _DetailScaffold<OnboardingCubit, Onboarding>(
        title: 'Employee Onboarding',
        asSheet: asSheet,
        create: () => OnboardingCubit(sl()),
        isEmpty: (o) => !o.hasOnboarding,
        empty: const EmptyStateView(
          icon: Icons.checklist_rounded,
          title: 'No onboarding',
          message: 'Onboarding applies to employees who joined through recruitment.',
        ),
        builder: (context, o) {
          final palette = context.palette;
          final theme = Theme.of(context);
          return [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.jobTitle ?? 'Onboarding', style: theme.textTheme.titleMedium),
                  Text(
                    [if (o.stage != null) o.stage!, if (o.joiningOn != null) 'Joining ${Fmt.date(o.joiningOn)}'].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: o.completionPercent / 100,
                      minHeight: 8,
                      backgroundColor: palette.surfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${o.completionPercent}% complete'
                    '${o.outstandingRequiredCount > 0 ? ' · ${o.outstandingRequiredCount} required left' : ''}',
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            const SectionHeader('Tasks'),
            if (o.tasks.isEmpty) const AppCard(child: Text('No tasks.')),
            for (final task in o.tasks) ...[
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(task.title + (task.isRequired ? ' *' : ''), style: theme.textTheme.titleSmall),
                          if (task.instructions != null && task.instructions!.isNotEmpty)
                            Text(task.instructions!, style: theme.textTheme.bodySmall),
                          if (task.owner.isNotEmpty) Text('Owner: ${task.owner}', style: theme.textTheme.labelSmall),
                        ],
                      ),
                    ),
                    if (task.status.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      StatusChip(label: task.status, tone: task.tone),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ];
        },
      );
}
