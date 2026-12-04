import 'package:flutter/material.dart';

/// HR brand colours from `scopedocs/screen-references/hr-mobile-visual-map.md`.
abstract final class AppColors {
  static const accent = Color(0xFF3478ED);
  static const accentDeep = Color(0xFF2F68D5);
  static const cyan = Color(0xFF26D9EA);
  static const textPrimary = Color(0xFF171717);
  static const textBody = Color(0xFF3F3F3F);
  static const textSecondary = Color(0xFF8A8A8A);
  static const background = Color(0xFFFCFCFC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF6F6F6);
  static const border = Color(0xFFE2E2E2);

  static const success = Color(0xFF78CE82);
  static const warning = Color(0xFFF5A444);
  static const danger = Color(0xFFD9342B);
  static const info = Color(0xFF3478ED);
  static const neutral = Color(0xFF8A8A8A);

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

  /// The approved HR palette (`scopedocs/screen-references/hr-mobile-visual-map.md`): blue
  /// primary, KPI tiles blue · cyan · amber, pale-blue interview cards.
  static const hr = ThemePreset(
    key: 'hr',
    name: 'HR Blue',
    description: 'The approved HR app palette.',
    primary: Color(0xFF3478ED),
    kpi: [Color(0xFF3478ED), Color(0xFF12BBDD), Color(0xFFFFC34E), Color(0xFF78CE82)],
    card: Color(0xFFEAF1FE),
    chart: Color(0xFF3478ED),
  );

  static const all = [
    hr,
    ThemePreset(
      key: 'navy',
      name: 'Navy',
      description: 'The MAUI HR app\'s navy and blue.',
      primary: Color(0xFF286BE6),
      kpi: [Color(0xFF142448), Color(0xFF14BEE4), Color(0xFFF2B52C), Color(0xFF39B87F)],
      card: Color(0xFFEAF1FF),
      chart: Color(0xFF286BE6),
    ),
    ThemePreset(
      key: 'teal',
      name: 'Teal',
      description: 'Teal and sea-glass widgets.',
      primary: Color(0xFF0E8FA8),
      kpi: [Color(0xFF0E8FA8), Color(0xFF26D9EA), Color(0xFFE3A437), Color(0xFF36A47B)],
      card: Color(0xFFE6F6F9),
      chart: Color(0xFF0E8FA8),
    ),
  ];

  static ThemePreset byKey(String? key) =>
      all.firstWhere((preset) => preset.key == key, orElse: () => hr);
}

/// HR status colours from the visual map. Keyed by lower-cased status name.
abstract final class HrStatusColors {
  static const shortlisted = Color(0xFF78CE82);
  static const active = Color(0xFF12BBDD);
  static const draft = Color(0xFFF5A444);
  static const pending = Color(0xFFF0CC21);
  static const danger = Color(0xFFD9342B);
  static const inactive = Color(0xFF3478ED);
  static const rating = Color(0xFFF2BE00);
  static const contactTint = Color(0xFFFFF4F4);
  static const cyanAction = Color(0xFF26D9EA);

  /// Colour for a job, application or interview status; `null` when unknown.
  static Color? of(String status) {
    final s = status.toLowerCase();
    if (s.contains('shortlist') || s.contains('hired') || s.contains('selected') || s.contains('complete')) return shortlisted;
    if (s.contains('reject') || s.contains('expired') || s.contains('cancel')) return danger;
    if (s.contains('pending') || s.contains('review') || s.contains('screen')) return pending;
    if (s.contains('draft')) return draft;
    if (s == 'active' || s.contains('open') || s.contains('published')) return active;
    if (s.contains('inactive') || s.contains('closed') || s.contains('interview') || s.contains('scheduled')) return inactive;
    return null;
  }
}
