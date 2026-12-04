import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Opens a detail screen as a sheet sliding up over the current screen, with a title and a
/// close button, as in the Kapsons designs (Employee Profile, Salary Details, Leave History).
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required Widget child}) =>
    showModalBottomSheet<T>(
      context: context,
      // Over the whole app, so the shell's bottom bar never covers the sheet.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg + 4))),
      builder: (sheetContext) => AppSheetFrame(title: title, child: child),
    );

/// Header (title + close) over a body that fills up to 90% of the screen height.
class AppSheetFrame extends StatelessWidget {
  const AppSheetFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight, minHeight: maxHeight * 0.45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.xs, 0),
            child: Row(
              children: [
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(child: child),
        ],
      ),
    );
  }
}
