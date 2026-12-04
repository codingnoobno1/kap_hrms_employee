import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// Gently pulses its children; wrap skeleton boxes in one of these.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: ExcludeSemantics(child: FadeTransition(opacity: _controller, child: widget.child)),
      );
}

/// A grey placeholder block.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = AppRadius.sm});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.palette.border,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Placeholder for a list of cards (default loading look for most screens).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.header = true});

  final int count;
  final bool header;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (header) ...[
              const SkeletonBox(height: 120, radius: AppRadius.lg),
              const SizedBox(height: AppSpacing.xl),
              const SkeletonBox(width: 140, height: 18),
              const SizedBox(height: AppSpacing.md),
            ],
            for (var i = 0; i < count; i++) ...[
              const _SkeletonRow(),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      );
}

/// Placeholder for a 2×2 KPI grid followed by rows.
class SkeletonDashboard extends StatelessWidget {
  const SkeletonDashboard({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonPulse(
        child: Column(
          children: [
            SkeletonBox(height: 96, radius: AppRadius.lg),
            SizedBox(height: AppSpacing.lg),
            Row(children: [
              Expanded(child: SkeletonBox(height: 110, radius: AppRadius.lg)),
              SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonBox(height: 110, radius: AppRadius.lg)),
            ]),
            SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(child: SkeletonBox(height: 110, radius: AppRadius.lg)),
              SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonBox(height: 110, radius: AppRadius.lg)),
            ]),
            SizedBox(height: AppSpacing.xl),
            _SkeletonRow(),
            SizedBox(height: AppSpacing.md),
            _SkeletonRow(),
          ],
        ),
      );
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          border: Border.all(color: context.palette.border),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Row(
          children: [
            SkeletonBox(width: 40, height: 40, radius: AppRadius.md),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 14),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 120, height: 12),
                ],
              ),
            ),
          ],
        ),
      );
}
