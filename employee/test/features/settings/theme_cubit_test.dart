import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/storage/preferences_store.dart';
import 'package:kapson_hrms/core/theme/theme_cubit.dart';

class _MemoryStore implements PreferencesStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  late _MemoryStore store;

  setUp(() => store = _MemoryStore());

  blocTest<ThemeCubit, ThemeSettings>(
    'restores saved settings',
    setUp: () => store.values.addAll({'theme.preset': 'ocean', 'theme.mode': 'dark'}),
    build: () => ThemeCubit(store),
    act: (cubit) => cubit.restore(),
    expect: () => [const ThemeSettings(presetKey: 'ocean', mode: ThemeMode.dark)],
  );

  blocTest<ThemeCubit, ThemeSettings>(
    'falls back to the defaults for unknown saved values',
    setUp: () => store.values.addAll({'theme.preset': 'neon', 'theme.mode': 'sepia'}),
    build: () => ThemeCubit(store),
    act: (cubit) => cubit.restore(),
    expect: () => [const ThemeSettings()],
  );

  blocTest<ThemeCubit, ThemeSettings>(
    'saves a new palette and mode',
    build: () => ThemeCubit(store),
    act: (cubit) async {
      await cubit.selectPreset('forest');
      await cubit.selectMode(ThemeMode.dark);
    },
    expect: () => [
      const ThemeSettings(presetKey: 'forest'),
      const ThemeSettings(presetKey: 'forest', mode: ThemeMode.dark),
    ],
    verify: (_) => expect(store.values, {'theme.preset': 'forest', 'theme.mode': 'dark'}),
  );

  test('starts in light Kapsons, as in the designs', () {
    expect(const ThemeSettings().presetKey, 'kapsons');
    expect(const ThemeSettings().mode, ThemeMode.light);
  });
}
