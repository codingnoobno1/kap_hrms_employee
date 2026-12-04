import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Replaces Flutter's red error screen for a widget that failed to build. In debug builds
/// it still shows the exception so it gets fixed.
class AppErrorWidget extends StatelessWidget {
  const AppErrorWidget({super.key, required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, color: Color(0xFFE5484D), size: 32),
                const SizedBox(height: 8),
                const Text(
                  'This part of the screen could not be shown.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 13),
                ),
                if (kDebugMode)
                  Text(
                    details.exceptionAsString(),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFE5484D), fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      );
}
