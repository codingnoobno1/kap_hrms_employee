import 'package:flutter/material.dart';

import '../bloc/load_cubit.dart';
import '../theme/app_tokens.dart';
import 'skeleton.dart';
import 'state_views.dart';

/// Renders a [LoadState] the same way on every screen:
///
/// * first load → [skeleton]
/// * failure with nothing to show → offline / coming soon / no access / error-with-retry
/// * data that [isEmpty] says is empty → [empty]
/// * data → [builder]'s children, with a banner when the last refresh failed
///
/// Always scrollable and wrapped in pull-to-refresh, so content never overflows a small
/// phone and every state can be refreshed.
class LoadStateView<T> extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.builder,
    this.isEmpty,
    this.empty,
    this.skeleton,
    this.padding = const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.xxl),
  });

  final LoadState<T> state;
  final Future<void> Function() onRefresh;
  final List<Widget> Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget? skeleton;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final data = state.data;
    final error = state.error;
    final List<Widget> children;
    // EW-105: when a refresh fails over data already on screen, the strip stays pinned above
    // the list (not scrolled away) and says how old the data is.
    final stale = data != null && state.status == LoadStatus.failure && error != null;

    if (data == null) {
      if (state.status == LoadStatus.failure && error != null) {
        children = [ErrorStateView(error: error, onRetry: onRefresh)];
      } else {
        children = [skeleton ?? const SkeletonList()];
      }
    } else if (isEmpty?.call(data) ?? false) {
      children = [
        empty ?? const EmptyStateView(),
      ];
    } else {
      children = [
        ...builder(context, data),
      ];
    }

    final list = RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: padding,
        children: children,
      ),
    );
    if (!stale) return list;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 0),
          child: InlineBanner.forError(error, onRetry: onRefresh, updatedAt: state.updatedAt),
        ),
        Expanded(child: list),
      ],
    );
  }
}
