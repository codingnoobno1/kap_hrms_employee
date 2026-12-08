import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Reads a bloc/cubit if present in the widget tree, returning `null` otherwise.
T? maybeBloc<T extends StateStreamableSource<Object?>>(
  BuildContext context, {
  bool listen = false,
}) {
  try {
    return BlocProvider.of<T>(context, listen: listen);
  } on ProviderNotFoundException {
    return null;
  } on FlutterError {
    return null;
  }
}
