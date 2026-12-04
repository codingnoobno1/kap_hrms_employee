import 'package:flutter/material.dart';

/// Brand colours, sampled from the MAUI employee app's `Tokens`.
abstract final class AppColors {
  static const accent = Color(0xFFFF6153);
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF8C8C8C);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF6F6F6);
  static const border = Color(0xFFEEEEEE);

  static const success = Color(0xFF2E9E62);
  static const warning = Color(0xFFE09A1F);
  static const danger = Color(0xFFE5484D);
  static const info = Color(0xFF4A6CD4);
  static const neutral = Color(0xFF8C8C8C);

  // Dark mode surfaces.
  static const darkBackground = Color(0xFF0F1115);
  static const darkSurface = Color(0xFF181B21);
  static const darkSurfaceMuted = Color(0xFF22262E);
  static const darkBorder = Color(0xFF2C313A);
  static const darkTextPrimary = Color(0xFFF3F4F6);
  static const darkTextSecondary = Color(0xFFA1A1AA);
}

abstract final class AppSpacing {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Horizontal page padding.
  static const page = 16.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const pill = 999.0;
}

/// A named palette from the MAUI app's Appearance screen.
class ThemePreset {
  const ThemePreset({
    required this.key,
    required this.name,
    required this.description,
    required this.primary,
    required this.kpi,
    required this.card,
    required this.chart,
  });

  final String key;
  final String name;
  final String description;
  final Color primary;

  /// The four Home KPI tile colours, in grid order.
  final List<Color> kpi;

  /// Tint behind interview rows.
  final Color card;
  final Color chart;

  static const kapsons = ThemePreset(
    key: 'kapsons',
    name: 'Kapsons Coral',
    description: 'The approved employee app palette.',
    primary: Color(0xFFFF6153),
    kpi: [Color(0xFFF16B85), Color(0xFF5669D8), Color(0xFF42A875), Color(0xFFE4A63A)],
    card: Color(0xFFFFF4F3),
    chart: Color(0xFF6D9BE0),
  );

  static const atelier = ThemePreset(
    key: 'atelier',
    name: 'Kapson Atelier',
    description: 'kapson.com ink, stone and gold. For a quieter retail look.',
    primary: Color(0xFF111111),
    kpi: [Color(0xFF111111), Color(0xFF9C7A3C), Color(0xFF3F3F42), Color(0xFF717176)],
    card: Color(0xFFF8F7F4),
    chart: Color(0xFF9C7A3C),
  );

  static const all = [
    kapsons,
    atelier,
    ThemePreset(
      key: 'ocean',
      name: 'Ocean',
      description: 'Blue, teal and sea-glass widgets.',
      primary: Color(0xFF1877C9),
      kpi: [Color(0xFF2F88D8), Color(0xFF27A7B8), Color(0xFF36A47B), Color(0xFFE3A437)],
      card: Color(0xFFEBF6FC),
      chart: Color(0xFF168FA8),
    ),
    ThemePreset(
      key: 'forest',
      name: 'Forest',
      description: 'Natural greens with warm highlights.',
      primary: Color(0xFF2E8B67),
      kpi: [Color(0xFF3A9D78), Color(0xFF68A85B), Color(0xFF91B84A), Color(0xFFD19A35)],
      card: Color(0xFFECF7F0),
      chart: Color(0xFF3B8F72),
    ),
    ThemePreset(
      key: 'violet',
      name: 'Violet',
      description: 'Purple, indigo and rose widgets.',
      primary: Color(0xFF7357D3),
      kpi: [Color(0xFFA45FC4), Color(0xFF596FDB), Color(0xFF8B68CA), Color(0xFFD58C64)],
      card: Color(0xFFF3EFFD),
      chart: Color(0xFF7063D6),
    ),
    ThemePreset(
      key: 'sunrise',
      name: 'Sunrise',
      description: 'Coral, amber and berry accents.',
      primary: Color(0xFFE96555),
      kpi: [Color(0xFFE56B78), Color(0xFFD98545), Color(0xFFB6659A), Color(0xFFE8AE3D)],
      card: Color(0xFFFFF1ED),
      chart: Color(0xFFD86C58),
    ),
  ];

  static ThemePreset byKey(String? key) =>
      all.firstWhere((preset) => preset.key == key, orElse: () => kapsons);
}
