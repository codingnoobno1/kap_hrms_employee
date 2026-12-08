import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/error_reporter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/load_state_view.dart';
import '../../../../core/widgets/state_views.dart';

/// A list screen over a [LoadCubit]: app bar, optional "new" button, pull-to-refresh and
/// the shared loading / empty / error states.
class PresenceListScaffold<C extends LoadCubit<List<T>>, T> extends StatelessWidget {
  const PresenceListScaffold({
    super.key,
    required this.title,
    required this.create,
    required this.itemBuilder,
    required this.empty,
    this.newLabel,
    this.onNew,
    this.header,
  });

  final String title;
  final C Function() create;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final EmptyStateView empty;
  final String? newLabel;

  /// Opens the "new" form. Returns `true` when something was submitted, to reload the list.
  final Future<bool?> Function(BuildContext context)? onNew;
  final List<Widget> Function(BuildContext context, List<T> items)? header;

  @override
  Widget build(BuildContext context) => BlocProvider<C>(
        create: (_) => create()..load(),
        child: Builder(
          builder: (context) {
            final cubit = context.read<C>();
            return Scaffold(
              appBar: AppBar(title: Text(title)),
              floatingActionButton: onNew == null
                  ? null
                  : FloatingActionButton.extended(
                      heroTag: 'new-$title',
                      icon: const Icon(Icons.add_rounded),
                      label: Text(newLabel ?? 'New'),
                      onPressed: () async {
                        final submitted = await onNew!(context);
                        if (submitted == true) cubit.refresh();
                      },
                    ),
              body: SafeArea(
                top: false,
                child: BlocBuilder<C, LoadState<List<T>>>(
                  builder: (context, state) => LoadStateView<List<T>>(
                    state: state,
                    onRefresh: cubit.refresh,
                    isEmpty: (items) => items.isEmpty && header == null,
                    empty: empty,
                    padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 96),
                    builder: (context, items) => [
                      ...?header?.call(context, items),
                      if (items.isEmpty && header != null) empty,
                      for (final item in items) ...[
                        itemBuilder(context, item),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
}

/// Asks before a write that cannot be taken back.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(cancelLabel)),
        TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(confirmLabel)),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for a reason (rejecting, cancelling). Returns `null` when cancelled.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String hint,
  required String confirmLabel,
  bool required = true,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _ReasonDialog(
        title: title,
        hint: hint,
        confirmLabel: confirmLabel,
        required: required,
      ),
    );

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.required,
  });

  final String title;
  final String hint;
  final String confirmLabel;
  final bool required;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text.trim();
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        maxLength: 500,
        decoration: InputDecoration(hintText: widget.hint),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: widget.required && text.isEmpty ? null : () => Navigator.pop(context, text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Shows the outcome of a write: [success] on `null`, otherwise the error.
void showOutcome(BuildContext context, AppException? error, String success) {
  if (!context.mounted) return;
  if (error == null) {
    AppSnackbar.success(context, success);
  } else {
    AppSnackbar.exception(context, error);
  }
}

/// A tappable field that shows a date and opens the date picker.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.enabled = true,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _PickerShell(
        label: label,
        text: value == null ? 'Choose a date' : Fmt.dayDate(value),
        icon: Icons.event_rounded,
        enabled: enabled,
        onTap: () async {
          final now = DateTime.now();
          final first = firstDate ?? DateTime(now.year - 1);
          final last = lastDate ?? DateTime(now.year + 1, 12, 31);
          var initial = value ?? now;
          if (initial.isBefore(first)) initial = first;
          if (initial.isAfter(last)) initial = last;
          final picked = await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last);
          if (picked != null) onChanged(DateTime(picked.year, picked.month, picked.day));
        },
      );
}

/// A tappable field that shows a time of day (as time since midnight) and opens the picker.
class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.label, required this.value, required this.onChanged, this.enabled = true});

  final String label;
  final Duration? value;
  final ValueChanged<Duration> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _PickerShell(
        label: label,
        text: value == null ? 'Choose a time' : Fmt.timeOfDay(value),
        icon: Icons.schedule_rounded,
        enabled: enabled,
        onTap: () async {
          final current = value ?? Duration(hours: TimeOfDay.now().hour, minutes: TimeOfDay.now().minute);
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: current.inHours.remainder(24), minute: current.inMinutes.remainder(60)),
          );
          if (picked != null) onChanged(Duration(hours: picked.hour, minutes: picked.minute));
        },
      );
}

class _PickerShell extends StatelessWidget {
  const _PickerShell({required this.label, required this.text, required this.icon, required this.onTap, required this.enabled});

  final String label;
  final String text;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: enabled ? onTap : null,
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), enabled: enabled),
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

/// The server's message and field errors under a form.
class FormErrorBox extends StatelessWidget {
  const FormErrorBox({super.key, required this.message, this.errors = const []});

  final String message;
  final List<String> errors;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: TextStyle(color: palette.danger, fontWeight: FontWeight.w600)),
          for (final e in errors) Text('• $e', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Busy state, error display and a stable idempotency key for a form screen.
///
/// The key is kept across retries of the same form, so a dropped connection cannot create
/// a second request; any edit to the form starts a new one.
mixin FormSubmitter<W extends StatefulWidget> on State<W> {
  bool busy = false;
  String? errorMessage;
  List<String> errorList = const [];
  String? _idempotencyKey;

  /// Call from every field's change handler.
  void formChanged() {
    _idempotencyKey = null;
    if (errorMessage != null) setState(() => errorMessage = null);
  }

  void showProblem(String message) => setState(() {
        errorMessage = message;
        errorList = const [];
      });

  /// Runs [call] with the form's idempotency key. On success pops the page with `true`
  /// and shows [success].
  Future<void> submit(Future<void> Function(String idempotencyKey) call, {required String success}) async {
    if (busy) return;
    setState(() {
      busy = true;
      errorMessage = null;
      errorList = const [];
    });
    try {
      await call(_idempotencyKey ??= ApiClient.newIdempotencyKey());
      if (!mounted) return;
      AppSnackbar.success(context, success);
      Navigator.of(context).pop(true);
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          errorMessage = error.message;
          errorList = error is ApiException ? error.errors : const [];
        });
      }
    } on Object catch (error, stack) {
      ErrorReporter.report(error, stack, context: W.toString());
      if (mounted) setState(() => errorMessage = 'Something went wrong. Try again shortly.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
