import 'package:cdtp_app/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts on the connection screen in Turkish',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    expect(find.text('Robota Bağlan'), findsOneWidget);
    expect(find.text('Bağlan'), findsOneWidget);

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Localizations.localeOf(context), const Locale('tr'));
  });

  testWidgets('connect button is disabled until an endpoint is set (MD-17)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    final FilledButton button =
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.text('Bağlantı ayarlarını gir'), findsOneWidget);
  });

  testWidgets('dark theme renders', (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.dark));

    final BuildContext context = tester.element(find.text('Robota Bağlan'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('primary button is at least 48 dp tall',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CdtpApp(themeMode: ThemeMode.light));

    final Size size = tester.getSize(find.byType(FilledButton));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
