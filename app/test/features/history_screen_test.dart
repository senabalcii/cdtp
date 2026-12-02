import 'package:cdtp_app/core/theme/app_theme.dart';
import 'package:cdtp_app/data/record/record_store.dart';
import 'package:cdtp_app/features/history/history_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Sink implements RecordSink {
  _Sink(this.records);

  final List<StoredRecord> records;

  @override
  Future<List<StoredRecord>> readAll() async => records;

  @override
  Future<StoredRecord> seal(Map<String, Object?> content,
          {String? videoPath}) =>
      throw UnimplementedError();
}

StoredRecord rec(int i, String task, bool passed,
        {String? session, bool broken = false}) =>
    StoredRecord(
      index: i,
      body: <String, Object?>{
        'task': task,
        'startedAt': '2026-12-02T21:0$i:00.000',
        'durationMs': 12000,
        'decision': <String, Object?>{'passed': passed, 'reasons': <String>[]},
        'criteria': <Object?>[
          <String, Object?>{
            'name': 'Mesafe',
            'tag': 'spec',
            'status': passed ? 'met' : 'failed',
            'measured': '1,00 m',
          },
        ],
        if (session != null)
          'rehearsal': <String, Object?>{'session': session, 'n': i},
      },
      hash: 'a' * 64,
      integrity: broken ? RecordIntegrity.broken : RecordIntegrity.ok,
      problem: broken ? 'kayıt değiştirilmiş' : null,
    );

void main() {
  Future<void> pump(WidgetTester tester, List<StoredRecord> r) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: HistoryScreen(records: _Sink(r)),
    ));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('empty history', (WidgetTester tester) async {
    await pump(tester, <StoredRecord>[]);
    expect(find.text('Henüz test yok.'), findsOneWidget);
  });

  testWidgets('list, filters and rehearsal summary', (WidgetTester tester) async {
    await pump(tester, <StoredRecord>[
      rec(1, 'integrated', true, session: 's1'),
      rec(2, 'integrated', true, session: 's1'),
      rec(3, 'integrated', false, session: 's1'),
      rec(4, 'guidance', true, broken: true),
    ]);
    expect(find.byKey(const Key('record-4')), findsOneWidget);
    expect(find.textContaining('2/3 Geçti'), findsOneWidget);
    await tester.tap(find.text('Kaldı'));
    await tester.pump();
    expect(find.byKey(const Key('record-3')), findsOneWidget);
    expect(find.byKey(const Key('record-1')), findsNothing);
    await tester.tap(find.text('Yönlendirme'));
    await tester.pump();
    expect(find.byKey(const Key('record-4')), findsOneWidget);
    await tester.tap(find.byKey(const Key('record-4')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecordViewScreen), findsOneWidget);
    expect(find.textContaining('Bütünlük bozuk'), findsOneWidget);
  });

  test('text report lists the decision and criteria', () {
    final String t = reportText(rec(1, 'guidance', true));
    expect(t, contains('Karar: GEÇTİ'));
    expect(t, contains('Mesafe'));
  });
}
