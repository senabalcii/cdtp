import 'package:cdtp_app/core/theme/app_colors.dart';
import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final MapEntry<String, AppColors> entry in <String, AppColors>{
    'light': AppColors.light,
    'dark': AppColors.dark,
  }.entries) {
    test('${entry.key} tokens meet 4.5:1 contrast on both surfaces', () {
      final AppColors c = entry.value;
      final List<Color> foregrounds = <Color>[
        c.primary,
        c.onSurface,
        c.muted,
        c.success,
        c.warning,
        c.danger,
      ];
      for (final Color bg in <Color>[c.surface, c.surfaceAlt]) {
        for (final Color fg in foregrounds) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5),
              reason: '$fg on $bg');
        }
      }
    });
  }

  test('themes expose status colours', () {
    expect(AppTheme.light.extension<StatusColors>()?.success,
        AppColors.light.success);
    expect(AppTheme.dark.extension<StatusColors>()?.danger,
        AppColors.dark.danger);
  });
}
