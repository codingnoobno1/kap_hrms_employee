import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// App-specific colours that `ColorScheme` has no slot for. Read with `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.surfaceMuted,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.kpi,
    required this.card,
    required this.chart,
  });

  factory AppPalette.from(ThemePreset preset, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return AppPalette(
      accent: preset.primary,
      textPrimary: dark ? AppColors.darkTextPrimary : AppColors.textPrimary,
      textSecondary: dark ? AppColors.darkTextSecondary : AppColors.textSecondary,
      surfaceMuted: dark ? AppColors.darkSurfaceMuted : AppColors.surfaceMuted,
      border: dark ? AppColors.darkBorder : AppColors.border,
      success: AppColors.success,
      warning: AppColors.warning,
      danger: AppColors.danger,
      info: AppColors.info,
      kpi: preset.kpi,
      card: dark ? Color.alphaBlend(preset.primary.withValues(alpha: 0.12), AppColors.darkSurface) : preset.card,
      chart: preset.chart,
    );
  }

  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color surfaceMuted;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final List<Color> kpi;
  final Color card;
  final Color chart;

  Color kpiAt(int index) => kpi[index % kpi.length];

  /// Maps a server tone (`StatusDto.Tone`, `KpiDto.Tone`, leave tone keys) to a colour.
  Color tone(String? tone) {
    switch ((tone ?? '').toLowerCase()) {
      case 'success':
      case 'positive':
      case 'good':
      case 'green':
      case 'approved':
      case 'present':
        return success;
      case 'warning':
      case 'amber':
      case 'pending':
      case 'caution':
        return warning;
      case 'danger':
      case 'error':
      case 'negative':
      case 'bad':
      case 'red':
      case 'critical':
        return danger;
      case 'info':
      case 'blue':
      case 'primary':
        return info;
      case 'accent':
      case 'brand':
        return accent;
      case 'pink':
        return const Color(0xFFE0568A);
      case 'purple':
        return const Color(0xFF8B5CF6);
      case 'teal':
        return const Color(0xFF14A3A0);
      default:
        return textSecondary;
    }
  }

  @override
  AppPalette copyWith({Color? accent}) => AppPalette(
        accent: accent ?? this.accent,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        surfaceMuted: surfaceMuted,
        border: border,
        success: success,
        warning: warning,
        danger: danger,
        info: info,
        kpi: kpi,
        card: card,
        chart: chart,
      );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      accent: c(accent, other.accent),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      border: c(border, other.border),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      danger: c(danger, other.danger),
      info: c(info, other.info),
      kpi: [for (var i = 0; i < kpi.length; i++) c(kpi[i], other.kpiAt(i))],
      card: c(card, other.card),
      chart: c(chart, other.chart),
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.from(ThemePreset.kapsons, Brightness.light);
}
