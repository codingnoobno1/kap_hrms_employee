import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/preferences_store.dart';
import 'app_tokens.dart';

final class ThemeSettings extends Equatable {
  // Light Kapsons is the default, as in the designs, until the user picks otherwise.
  const ThemeSettings({this.presetKey = 'kapsons', this.mode = ThemeMode.light});

  final String presetKey;
  final ThemeMode mode;

  ThemePreset get preset => ThemePreset.byKey(presetKey);

  @override
  List<Object?> get props => [presetKey, mode];
}

/// The chosen palette and light/dark mode, remembered across launches.
class ThemeCubit extends Cubit<ThemeSettings> {
  ThemeCubit(this._store) : super(const ThemeSettings());

  static const _presetKey = 'theme.preset';
  static const _modeKey = 'theme.mode';

  final PreferencesStore _store;

  Future<void> restore() async {
    final preset = await _store.read(_presetKey);
    final mode = await _store.read(_modeKey);
    if (isClosed) return;
    emit(ThemeSettings(
      presetKey: ThemePreset.byKey(preset).key,
      mode: ThemeMode.values.firstWhere((m) => m.name == mode, orElse: () => ThemeMode.light),
    ));
  }

  Future<void> selectPreset(String key) async {
    final preset = ThemePreset.byKey(key);
    emit(ThemeSettings(presetKey: preset.key, mode: state.mode));
    await _store.write(_presetKey, preset.key);
  }

  Future<void> selectMode(ThemeMode mode) async {
    emit(ThemeSettings(presetKey: state.presetKey, mode: mode));
    await _store.write(_modeKey, mode.name);
  }
}
