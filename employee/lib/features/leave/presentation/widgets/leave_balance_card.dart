import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/leave_models.dart';

/// Blush-tinted Leave Balance summary card with a coral left accent bar, matching the
/// Kapsons Apply Leave design (`reference/screens/30-apply-leave.png`).
class LeaveBalanceCard extends StatelessWidget {
  const LeaveBalanceCard({
    super.key,
    required this.balances,
    this.showBreakdown = false,
  });

  final List<LeaveBalance> balances;
  final bool showBreakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final bg = dark
        ? palette.accent.withValues(alpha: 0.12)
        : Color.alphaBlend(palette.accent.withValues(alpha: 0.08), Colors.white);
    final dividerColor = palette.accent.withValues(alpha: dark ? 0.22 : 0.14);
    final labelColor = dark ? palette.textSecondary : const Color(0xFF4B5563);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          border: Border(left: BorderSide(color: palette.accent, width: 4)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('📅', style: TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Leave Balance',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (balances.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'No leave balances for this year.',
                    style: theme.textTheme.bodySmall?.copyWith(color: labelColor),
                  ),
                )
              else
                for (var i = 0; i < balances.length; i++) ...[
                  _BalanceRow(
                    balance: balances[i],
                    labelColor: labelColor,
                    accentColor: palette.accent,
                    showBreakdown: showBreakdown,
                  ),
                  if (i < balances.length - 1) Divider(height: 1, thickness: 1, color: dividerColor),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.balance,
    required this.labelColor,
    required this.accentColor,
    required this.showBreakdown,
  });

  final LeaveBalance balance;
  final Color labelColor;
  final Color accentColor;
  final bool showBreakdown;

  String _unitText() {
    final unit = balance.unit.trim().isEmpty ? 'days' : balance.unit.trim().toLowerCase();
    if (unit == 'days' || unit == 'day') {
      return balance.available == 1 ? 'day' : 'days';
    }
    return balance.unit.trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${balance.typeName}:',
                  style: theme.textTheme.bodyMedium?.copyWith(color: labelColor),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${Fmt.number(balance.available)} ${_unitText()}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (showBreakdown && (balance.used > 0 || balance.pending > 0))
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Used ${Fmt.number(balance.used)} · Pending ${Fmt.number(balance.pending)}',
                style: theme.textTheme.labelSmall?.copyWith(color: context.palette.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
