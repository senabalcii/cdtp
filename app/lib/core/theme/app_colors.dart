import 'package:material_ui/material_ui.dart';

/// Colour tokens from docs/design/tokens.md.
@immutable
class AppColors {
  const AppColors({
    required this.primary,
    required this.surface,
    required this.surfaceAlt,
    required this.onSurface,
    required this.muted,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color primary;
  final Color surface;
  final Color surfaceAlt;
  final Color onSurface;
  final Color muted;
  final Color success;
  final Color warning;
  final Color danger;

  static const AppColors light = AppColors(
    primary: Color(0xFF0B5CAD),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF2F4F7),
    onSurface: Color(0xFF14171A),
    muted: Color(0xFF5B6470),
    success: Color(0xFF1E7B3A),
    warning: Color(0xFFA15C00),
    danger: Color(0xFFB3261E),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFF7FB6F0),
    surface: Color(0xFF121417),
    surfaceAlt: Color(0xFF1C1F24),
    onSurface: Color(0xFFE8EAED),
    muted: Color(0xFF9AA3AE),
    success: Color(0xFF5CCB7E),
    warning: Color(0xFFF0B35A),
    danger: Color(0xFFF2867E),
  );
}

/// Makes [AppColors] reachable through `Theme.of(context).extension<StatusColors>()`.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.muted,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color muted;

  @override
  StatusColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? muted,
  }) {
    return StatusColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      muted: muted ?? this.muted,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) {
      return this;
    }
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}
