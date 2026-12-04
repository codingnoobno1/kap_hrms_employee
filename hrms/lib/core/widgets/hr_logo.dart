import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The HR mark: the "H" and dot from the MAUI HR app's `appicon.svg`, filled with the
/// blue-to-cyan gradient the reference screens use.
class HrLogoMark extends StatelessWidget {
  const HrLogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'HR Management',
        image: true,
        child: CustomPaint(size: Size.square(size), painter: _HrMarkPainter()),
      );
}

class _HrMarkPainter extends CustomPainter {
  static const _blue = Color(0xFF3478ED);
  static const _cyan = Color(0xFF14BEE4);

  @override
  void paint(Canvas canvas, Size size) {
    // The SVG path in a 512 box: M126 122h70v110h120V122h70v268h-70V282H196v108h-70z
    final s = size.width / 512;
    final h = Path()
      ..moveTo(126 * s, 122 * s)
      ..relativeLineTo(70 * s, 0)
      ..relativeLineTo(0, 110 * s)
      ..relativeLineTo(120 * s, 0)
      ..lineTo(316 * s, 122 * s)
      ..relativeLineTo(70 * s, 0)
      ..relativeLineTo(0, 268 * s)
      ..relativeLineTo(-70 * s, 0)
      ..lineTo(316 * s, 282 * s)
      ..lineTo(196 * s, 282 * s)
      ..relativeLineTo(0, 108 * s)
      ..relativeLineTo(-70 * s, 0)
      ..close();

    final bounds = Rect.fromLTWH(126 * s, 122 * s, 260 * s, 268 * s);
    final gradient = const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [_blue, _cyan],
    ).createShader(bounds);

    canvas.drawPath(h, Paint()..shader = gradient);
    // The dot sits on the right post, as in the SVG (cx 366, cy 150, r 42), with a white
    // gap so it reads as a separate mark.
    final centre = Offset(366 * s, 150 * s);
    canvas.drawCircle(centre, 52 * s, Paint()..color = Colors.white);
    canvas.drawCircle(centre, 42 * s, Paint()..color = _cyan);
  }

  @override
  bool shouldRepaint(_HrMarkPainter oldDelegate) => false;
}

/// Mark plus the "HR Management" wordmark, as in the header of every reference screen.
class HrLogo extends StatelessWidget {
  const HrLogo({super.key, this.markSize = 40, this.subtitle, this.inline = false});

  final double markSize;

  /// Shown under the wordmark (the drawer uses the product line).
  final String? subtitle;

  /// "HR Management" on one line (drawer) instead of two (header).
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final strong = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: palette.textPrimary, height: 1.05);
    final light = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400, color: palette.textPrimary, height: 1.05);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HrLogoMark(size: markSize),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (inline)
                Text.rich(TextSpan(children: [TextSpan(text: 'HR ', style: strong), TextSpan(text: 'Management', style: light)]))
              else ...[
                Text('HR', style: strong),
                Text('Management', style: light),
              ],
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: palette.textSecondary, height: 1.2),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
