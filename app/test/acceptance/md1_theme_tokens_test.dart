// MD-1 acceptance (Tester): light/dark themes checked against the literal
// values in docs/design/tokens.md, not against AppColors.
import 'package:cdtp_app/core/theme/app_colors.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

class _Tokens {
  const _Tokens({
    required this.brightness,
    required this.primary,
    required this.surface,
    required this.surfaceAlt,
    required this.onSurface,
    required this.muted,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Brightness brightness;
  final Color primary;
  final Color surface;
  final Color surfaceAlt;
  final Color onSurface;
  final Color muted;
  final Color success;
  final Color warning;
  final Color danger;
}

const _Tokens _lightTokens = _Tokens(
  brightness: Brightness.light,
  primary: Color(0xFF0B5CAD),
  surface: Color(0xFFFFFFFF),
  surfaceAlt: Color(0xFFF2F4F7),
  onSurface: Color(0xFF14171A),
  muted: Color(0xFF5B6470),
  success: Color(0xFF1E7B3A),
  warning: Color(0xFFA15C00),
  danger: Color(0xFFB3261E),
);

const _Tokens _darkTokens = _Tokens(
  brightness: Brightness.dark,
  primary: Color(0xFF7FB6F0),
  surface: Color(0xFF121417),
  surfaceAlt: Color(0xFF1C1F24),
  onSurface: Color(0xFFE8EAED),
  muted: Color(0xFF9AA3AE),
  success: Color(0xFF5CCB7E),
  warning: Color(0xFFF0B35A),
  danger: Color(0xFFF2867E),
);

void main() {
  final Map<String, (ThemeData, _Tokens)> themes =
      <String, (ThemeData, _Tokens)>{
    'light': (AppTheme.light, _lightTokens),
    'dark': (AppTheme.dark, _darkTokens),
  };

  for (final MapEntry<String, (ThemeData, _Tokens)> entry in themes.entries) {
    final String name = entry.key;
    final ThemeData theme = entry.value.$1;
    final _Tokens t = entry.value.$2;

    group('$name theme', () {
      test('has the right brightness', () {
        expect(theme.brightness, t.brightness);
        expect(theme.colorScheme.brightness, t.brightness);
      });

      test('colour scheme uses the tokens', () {
        expect(theme.colorScheme.primary, t.primary);
        expect(theme.colorScheme.surface, t.surface);
        expect(theme.colorScheme.onSurface, t.onSurface);
        expect(theme.colorScheme.onSurfaceVariant, t.muted);
        expect(theme.colorScheme.error, t.danger);
        expect(theme.scaffoldBackgroundColor, t.surface);
        expect(theme.cardTheme.color, t.surfaceAlt);
      });

      test('status colours come from the tokens', () {
        expect(theme.extension<StatusColors>(), isNotNull);
        final StatusColors status = theme.extension<StatusColors>()!;
        expect(status.success, t.success);
        expect(status.warning, t.warning);
        expect(status.danger, t.danger);
        expect(status.muted, t.muted);
      });

      test('text on primary buttons meets 4.5:1 contrast', () {
        expect(
          _contrast(theme.colorScheme.onPrimary, theme.colorScheme.primary),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('typography follows the token sizes and weights', () {
        final TextTheme text = theme.textTheme;
        expect(text.displayLarge!.fontSize, 56);
        expect(text.displayLarge!.fontWeight, FontWeight.w700);
        expect(text.displayLarge!.fontFeatures,
            contains(const FontFeature.tabularFigures()));
        expect(text.headlineMedium!.fontSize, 36);
        expect(text.headlineMedium!.fontWeight, FontWeight.w600);
        expect(text.headlineMedium!.fontFeatures,
            contains(const FontFeature.tabularFigures()));
        expect(text.titleLarge!.fontSize, 22);
        expect(text.titleLarge!.fontWeight, FontWeight.w600);
        expect(text.bodyLarge!.fontSize, 16);
        expect(text.bodyLarge!.fontWeight, FontWeight.w400);
        expect(text.labelLarge!.fontSize, 14);
        expect(text.labelLarge!.fontWeight, FontWeight.w500);
        expect(text.bodyLarge!.color, t.onSurface);
        expect(text.displayLarge!.color, t.onSurface);
      });

      test('card radius is 16 dp', () {
        expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
        final RoundedRectangleBorder border =
            theme.cardTheme.shape! as RoundedRectangleBorder;
        expect(border.borderRadius, BorderRadius.circular(16));
      });
    });
  }
}
