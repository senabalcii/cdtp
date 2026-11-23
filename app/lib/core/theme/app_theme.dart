import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builds the light and dark themes from the design tokens
/// (docs/design/tokens.md).
abstract final class AppTheme {
  static ThemeData get light => _build(AppColors.light, Brightness.light);

  static ThemeData get dark => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: brightness,
    ).copyWith(
      primary: c.primary,
      onPrimary: brightness == Brightness.light
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF0A1B2E),
      surface: c.surface,
      onSurface: c.onSurface,
      surfaceContainerHighest: c.surfaceAlt,
      onSurfaceVariant: c.muted,
      error: c.danger,
    );

    const TextTheme baseText = TextTheme(
      displayLarge: TextStyle(
        fontSize: 56,
        fontWeight: FontWeight.w700,
        fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
      ),
      headlineMedium: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
      ),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
      bodyMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.surface,
      textTheme: baseText.apply(
        bodyColor: c.onSurface,
        displayColor: c.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surfaceAlt,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      extensions: <ThemeExtension<dynamic>>[
        StatusColors(
          success: c.success,
          warning: c.warning,
          danger: c.danger,
          muted: c.muted,
        ),
      ],
    );
  }
}
