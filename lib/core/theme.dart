import 'package:flutter/material.dart';

class AppTheme {
  static const accent = Color(0xFFE16814);

  // Near-black neutrals (no blue cast)
  static const _darkBg = Color(0xFF0A0A0A);
  static const _darkSurface = Color(0xFF121212);
  static const _darkCard = Color(0xFF161616);
  static const _darkElevated = Color(0xFF1C1C1C);
  static const _darkBorder = Color(0xFF2A2A2A);

  static const _lightBg = Color(0xFFFAFAFA);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightCard = Color(0xFFF3F3F3);
  static const _lightBorder = Color(0xFFD0D0D0);
  static const _lightPrimaryText = Color(0xFF111111);
  static const _lightSecondaryText = Color(0xFF333333);
  static const _lightMutedText = Color(0xFF4A4A4A);

  static ThemeData light() {
    final scheme = ColorScheme.light(
      primary: accent,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFFFE0C7),
      onPrimaryContainer: const Color(0xFF4A2200),
      secondary: accent,
      onSecondary: Colors.white,
      surface: _lightSurface,
      onSurface: _lightPrimaryText,
      onSurfaceVariant: _lightSecondaryText,
      outline: _lightBorder,
      outlineVariant: const Color(0xFFE2E2E2),
      surfaceContainerLowest: _lightSurface,
      surfaceContainerLow: _lightCard,
      surfaceContainerHighest: const Color(0xFFE8E8E8),
    );
    return _base(
      scheme,
      scaffold: _lightBg,
      card: _lightCard,
      mutedText: _lightMutedText,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF5A2A0A),
      onPrimaryContainer: const Color(0xFFFFDCC2),
      secondary: accent,
      onSecondary: Colors.white,
      surface: _darkSurface,
      onSurface: const Color(0xFFF2F2F2),
      onSurfaceVariant: const Color(0xFFB5B5B5),
      outline: _darkBorder,
      outlineVariant: const Color(0xFF222222),
      surfaceContainerLowest: _darkCard,
      surfaceContainerLow: _darkElevated,
      surfaceContainerHighest: const Color(0xFF222222),
    );
    return _base(
      scheme,
      scaffold: _darkBg,
      card: _darkCard,
      mutedText: const Color(0xFFA0A0A0),
    );
  }

  static ThemeData _base(
    ColorScheme scheme, {
    required Color scaffold,
    required Color card,
    required Color mutedText,
  }) {
    final baseText = (scheme.brightness == Brightness.dark
            ? Typography.material2021(platform: TargetPlatform.linux).white
            : Typography.material2021(platform: TargetPlatform.linux).black)
        .apply(
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.comfortable,
      scaffoldBackgroundColor: scaffold,
      textTheme: baseText.copyWith(
        bodyLarge: baseText.bodyLarge?.copyWith(color: scheme.onSurface),
        bodyMedium: baseText.bodyMedium?.copyWith(color: scheme.onSurface),
        bodySmall: baseText.bodySmall?.copyWith(color: mutedText),
        titleLarge: baseText.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: baseText.titleMedium?.copyWith(color: scheme.onSurface),
        titleSmall: baseText.titleSmall?.copyWith(color: scheme.onSurface),
        labelLarge: baseText.labelLarge?.copyWith(color: scheme.onSurface),
        labelMedium: baseText.labelMedium?.copyWith(color: mutedText),
        labelSmall: baseText.labelSmall?.copyWith(color: mutedText),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.85)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: const BorderSide(color: accent),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
        hintStyle: TextStyle(color: mutedText),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: scheme.outline),
        selectedColor: accent.withValues(alpha: 0.18),
        checkmarkColor: accent,
        labelStyle: TextStyle(color: scheme.onSurface),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.85),
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
