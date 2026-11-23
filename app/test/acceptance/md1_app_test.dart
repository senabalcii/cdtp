// MD-1 acceptance (Tester): Turkish UI and light/dark theme in the running
// app, plus the ADR-006 import rule.
import 'dart:io';

import 'package:cdtp_app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Material widgets use Turkish localizations',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Localizations.localeOf(context).languageCode, 'tr');
    final MaterialLocalizations l10n = MaterialLocalizations.of(context);
    expect(l10n.cancelButtonLabel.toLowerCase(), isNot('cancel'));
    expect(l10n.okButtonLabel.toLowerCase(), 'tamam');
  });

  testWidgets('app title is Turkish', (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    final MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'CDTP Değerlendirme');
  });

  testWidgets('light mode paints the light surface',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Theme.of(context).brightness, Brightness.light);
    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
        const Color(0xFFFFFFFF));
  });

  testWidgets('dark mode paints the dark surface', (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.dark));

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF121417));
  });

  testWidgets('default (system) mode follows a dark platform setting',
      (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const CdtpApp());

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('default (system) mode follows a light platform setting',
      (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const CdtpApp());

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Theme.of(context).brightness, Brightness.light);
  });

  testWidgets('main action button is 64 dp tall (design token)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    expect(tester.getSize(find.byType(FilledButton)).height, 64);
  });

  test('no file imports package:flutter/material.dart (ADR-006)', () {
    final List<String> offenders = <String>[];
    for (final String root in <String>['lib', 'test']) {
      for (final FileSystemEntity entity
          in Directory(root).listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final String source = entity.readAsStringSync();
          if (RegExp(r'''import\s+['"]package:flutter/material\.dart['"]''')
              .hasMatch(source)) {
            offenders.add(entity.path);
          }
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
