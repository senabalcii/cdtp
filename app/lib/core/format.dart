/// Turkish number and time formatting shared by the screens.
library;

/// Turkish decimal formatting: 1.04 → "1,0" with [digits] = 1.
String formatDecimal(double value, int digits) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');

/// Seconds with [digits] decimals: 30 s → "30 s", 3 s with 1 digit → "3,0 s".
String formatSeconds(Duration d, {int digits = 0}) =>
    '${formatDecimal(d.inMicroseconds / Duration.microsecondsPerSecond, digits)} s';

/// Metres with [digits] decimals: 0.8 → "0,80 m".
String formatMetres(double m, {int digits = 2}) => '${formatDecimal(m, digits)} m';

/// Centimetres without decimals: 0.2 → "20 cm".
String formatCentimetres(double m) => '${(m * 100).round()} cm';

/// Degrees without decimals: 45.0 → "45°".
String formatDegrees(double deg) =>
    deg == deg.roundToDouble() ? '${deg.round()}°' : '${formatDecimal(deg, 1)}°';

/// Stopwatch format `mm:ss.d`, truncated (never rounded up) to 0,1 s, so the
/// display never shows a tenth that has not passed yet. Negative values
/// count as zero. Minutes keep growing past 59.
String formatElapsed(Duration d) {
  final int tenths = d.isNegative ? 0 : d.inMilliseconds ~/ 100;
  final int minutes = tenths ~/ 600;
  final int seconds = (tenths ~/ 10) % 60;
  final int tenth = tenths % 10;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}.$tenth';
}
