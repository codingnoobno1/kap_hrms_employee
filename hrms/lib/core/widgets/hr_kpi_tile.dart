import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Reference 01's KPI tile: a vertical colour gradient, icon and title at the top, the value
/// on a translucent wave across the bottom.
class HrKpiTile extends StatelessWidget {
  const HrKpiTile({super.key, required this.title, required this.value, required this.color, required this.icon, this.onTap});

  final String title;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      button: onTap != null,
      label: '$title: $value',
      excludeSemantics: true,
      child: Material(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        color: color,
        elevation: 2,
        shadowColor: color.withValues(alpha: 0.5),
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(color, Colors.white, 0.08)!, Color.lerp(color, Colors.black, 0.06)!],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  top: null,
                  child: ClipPath(
                    clipper: _WaveClipper(),
                    child: Container(height: 72, color: Colors.white.withValues(alpha: 0.22)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: Colors.white, size: 28),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FittedBox(
                        child: Text(
                          value,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 34, height: 1.1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, size.height * 0.35)
    ..quadraticBezierTo(size.width * 0.25, 0, size.width * 0.55, size.height * 0.12)
    ..quadraticBezierTo(size.width * 0.8, size.height * 0.2, size.width, size.height * 0.05)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_WaveClipper oldClipper) => false;
}

/// Picks an icon for a server KPI key.
IconData iconForHrKpi(String key) {
  final k = key.toLowerCase();
  if (k.contains('active') || k.contains('live')) return Icons.fact_check_outlined;
  if (k.contains('job') || k.contains('opening')) return Icons.assignment_turned_in_outlined;
  if (k.contains('applic') || k.contains('candidate') || k.contains('cv')) return Icons.people_alt_outlined;
  if (k.contains('interview')) return Icons.event_note_outlined;
  if (k.contains('offer') || k.contains('hire')) return Icons.handshake_outlined;
  return Icons.insights_outlined;
}
