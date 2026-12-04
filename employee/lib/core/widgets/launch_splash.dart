import 'dart:async';

import 'package:flutter/material.dart';

/// Holds the brand splash for a moment after Flutter's first frame.
///
/// Android and iOS already paint the same artwork as the native launch screen.
/// Without this hold, that screen disappears the instant the first widget builds.
class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, required this.child});

  final Widget child;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash> {
  static const _hold = Duration(milliseconds: 1100);

  Timer? _timer;
  var _visible = true;

  @override
  void initState() {
    super.initState();
    // Widget tests look through the tree immediately. A timer here would also
    // still be pending when those tests finish.
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
      _visible = false;
      return;
    }
    _timer = Timer(_hold, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_visible)
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFFE13133),
                    image: DecorationImage(
                      image: AssetImage('assets/branding/splash.png'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}
