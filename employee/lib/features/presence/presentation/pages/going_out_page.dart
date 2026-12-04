import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/presence_models.dart';
import '../../domain/presence_repository.dart';
import '../cubit/presence_cubits.dart';
import '../widgets/presence_widgets.dart';

/// E07. Going out / I'm back: tell HR you are stepping out, and record your return.
class GoingOutPage extends StatelessWidget {
  const GoingOutPage({super.key});

  @override
  Widget build(BuildContext context) => PresenceListScaffold<MovementCubit, Movement>(
        title: 'Going out',
        create: () => MovementCubit(sl()),
        empty: const EmptyStateView(
          icon: Icons.directions_walk_rounded,
          title: 'No outings recorded',
          message: 'Tap "Going out" before you step out of the premises during work hours.',
        ),
        header: (context, rows) {
          final open = rows.where((m) => m.isOpen).firstOrNull;
          return [
            if (open != null) _OpenCard(movement: open) else const _GoOutCard(),
            if (rows.any((m) => !m.isOpen)) const SectionHeader('History'),
          ];
        },
        itemBuilder: (context, m) => m.isOpen ? const SizedBox.shrink() : _MovementTile(movement: m),
      );
}

class _OpenCard extends StatelessWidget {
  const _OpenCard({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final color = movement.isOverdue ? palette.danger : palette.warning;
    return AppCard(
      color: color.withValues(alpha: 0.08),
      borderColor: color.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.directions_walk_rounded, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('${movement.kind} · out since ${Fmt.time(movement.goingOut)}', style: theme.textTheme.titleSmall),
              ),
              if (movement.isOverdue) StatusChip(label: 'Overdue', color: palette.danger),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Expected back ${Fmt.time(movement.expectedReturn)}', style: theme.textTheme.bodySmall),
          if (movement.detail.isNotEmpty) Text(movement.detail, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          AppPrimaryButton(
            label: "I'm back",
            icon: Icons.login_rounded,
            onPressed: () async {
              final cubit = context.read<MovementCubit>();
              final error = await cubit.recordReturn(movement);
              if (context.mounted) showOutcome(context, error, 'Welcome back — your return is recorded.');
            },
          ),
        ],
      ),
    );
  }
}

class _GoOutCard extends StatelessWidget {
  const _GoOutCard();

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stepping out?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Let HR know where you are going and when you will be back. Tap "I\'m back" on return.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              label: 'Going out',
              icon: Icons.logout_rounded,
              onPressed: () async {
                final cubit = context.read<MovementCubit>();
                final done = await context.push<bool>(Routes.declareOut);
                if (done == true) cubit.refresh();
              },
            ),
          ],
        ),
      );
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconTile(icon: Icons.directions_walk_rounded, color: context.palette.info, size: 36),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${movement.kind} · ${Fmt.dayDate(movement.goingOut)}', style: theme.textTheme.titleSmall),
                Text(
                  '${Fmt.time(movement.goingOut)} – ${Fmt.time(movement.actualReturn)}'
                  '${movement.minutesOut > 0 ? ' · ${Fmt.hours(Duration(minutes: movement.minutesOut))}' : ''}',
                  style: theme.textTheme.bodySmall,
                ),
                if (movement.detail.isNotEmpty)
                  Text(movement.detail, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Going out" form: personal or official, expected return, and what for.
class DeclareOutPage extends StatefulWidget {
  const DeclareOutPage({super.key});

  @override
  State<DeclareOutPage> createState() => _DeclareOutPageState();
}

class _DeclareOutPageState extends State<DeclareOutPage> with FormSubmitter {
  final _detail = TextEditingController();
  final _destination = TextEditingController();
  bool _official = false;
  Duration? _back;

  @override
  void dispose() {
    _detail.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final detail = _detail.text.trim();
    if (detail.isEmpty) return showProblem('Say why you are going out.');
    if (_back == null) return showProblem('Choose when you expect to be back.');
    final today = DateUtils.dateOnly(DateTime.now());
    final expected = today.add(_back!);
    if (!expected.isAfter(DateTime.now())) return showProblem('The return time must be later than now.');

    await submit(
      (key) => sl<PresenceRepository>().declareOut(
        official: _official,
        expectedReturn: expected,
        detail: detail,
        destination: _destination.text.trim(),
        idempotencyKey: key,
      ),
      success: "Recorded. Tap I'm back when you return.",
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Going out')),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Personal'), icon: Icon(Icons.person_outline_rounded)),
                  ButtonSegment(value: true, label: Text('Official'), icon: Icon(Icons.work_outline_rounded)),
                ],
                selected: {_official},
                onSelectionChanged: busy
                    ? null
                    : (s) {
                        setState(() => _official = s.first);
                        formChanged();
                      },
              ),
              const SizedBox(height: AppSpacing.lg),
              TimeField(
                label: 'Expected back at',
                value: _back,
                enabled: !busy,
                onChanged: (t) {
                  setState(() => _back = t);
                  formChanged();
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _detail,
                label: 'Reason',
                hint: 'Doctor appointment, bank, client visit…',
                maxLines: 3,
                maxLength: 500,
                enabled: !busy,
                onChanged: (_) => formChanged(),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _destination,
                label: 'Where (optional)',
                maxLength: 200,
                enabled: !busy,
                onChanged: (_) => formChanged(),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                FormErrorBox(message: errorMessage!, errors: errorList),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(label: 'Record going out', icon: Icons.logout_rounded, loading: busy, onPressed: _submit),
            ],
          ),
        ),
      );
}
