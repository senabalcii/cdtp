import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../data/record/record_codec.dart';
import '../../data/record/record_store.dart';
import '../../domain/task/test_task.dart';
import '../tasks/task_catalog.dart';

/// Filter chips of S7.
enum HistoryFilter { all, staticBalance, guidance, charging, integrated, passed, failed }

/// S7 Geçmiş (docs/design/screens/s7-history.md, MD-12, MD-14): sealed
/// records with decision, task, date, duration and integrity; rehearsal
/// sessions grouped with their x/4 summary; a record opens read-only.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen(
      {super.key, required this.records, this.embedded = false});

  final RecordSink records;

  /// Shown as the "Raporlar" tab of S2: the dashboard owns the app bar.
  final bool embedded;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  HistoryFilter _filter = HistoryFilter.all;
  late Future<List<StoredRecord>> _all = widget.records.readAll();

  bool _matches(StoredRecord r) {
    final String? task = r.body['task'] as String?;
    final bool? passed = (r.body['decision'] as Map<String, Object?>?)?['passed'] as bool?;
    return switch (_filter) {
      HistoryFilter.all => true,
      HistoryFilter.staticBalance => task == TaskKind.staticBalance.name,
      HistoryFilter.guidance => task == TaskKind.guidance.name,
      HistoryFilter.charging => task == TaskKind.charging.name,
      HistoryFilter.integrated => task == TaskKind.integrated.name,
      HistoryFilter.passed => passed ?? false,
      HistoryFilter.failed => passed == false,
    };
  }

  static String filterLabel(HistoryFilter f) => switch (f) {
        HistoryFilter.all => 'Tümü',
        HistoryFilter.staticBalance => 'Denge',
        HistoryFilter.guidance => 'Yönlendirme',
        HistoryFilter.charging => 'Şarj',
        HistoryFilter.integrated => 'Bütünleşik',
        HistoryFilter.passed => 'Geçti',
        HistoryFilter.failed => 'Kaldı',
      };

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('Geçmiş')),
      body: SafeArea(
        child: FutureBuilder<List<StoredRecord>>(
          future: _all,
          builder: (BuildContext context, AsyncSnapshot<List<StoredRecord>> snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final List<StoredRecord> all =
                (snap.data ?? const <StoredRecord>[]).reversed.toList();
            final List<StoredRecord> shown = all.where(_matches).toList();
            return RefreshIndicator(
              onRefresh: () async {
                setState(() => _all = widget.records.readAll());
                await _all;
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final HistoryFilter f in HistoryFilter.values)
                        ChoiceChip(
                          label: Text(filterLabel(f)),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._rehearsals(all, colors),
                  if (shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 32),
                      child: Center(child: Text('Henüz test yok.')),
                    ),
                  for (final StoredRecord r in shown) _RecordTile(r, colors),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// "Prova – 02.12 21:10 · 3/4 Geçti" per rehearsal session (MD-14).
  List<Widget> _rehearsals(List<StoredRecord> all, StatusColors colors) {
    final Map<String, List<StoredRecord>> groups = <String, List<StoredRecord>>{};
    for (final StoredRecord r in all) {
      final Object? reh = r.body['rehearsal'];
      if (reh is Map<String, Object?> && reh['session'] is String) {
        groups.putIfAbsent(reh['session']! as String, () => <StoredRecord>[]).add(r);
      }
    }
    return <Widget>[
      for (final MapEntry<String, List<StoredRecord>> g in groups.entries)
        Card(
          key: Key('rehearsal-${g.key}'),
          child: ListTile(
            leading: const Icon(Icons.flag),
            title: Text('Prova – ${_date(g.key)} · '
                '${g.value.where(_passed).length}/${g.value.length} Geçti'),
          ),
        ),
    ];
  }

  static bool _passed(StoredRecord r) =>
      ((r.body['decision'] as Map<String, Object?>?)?['passed'] as bool?) ?? false;
}

String _date(String iso) {
  final DateTime? d = DateTime.tryParse(iso);
  if (d == null) {
    return iso;
  }
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(this.r, this.colors);

  final StoredRecord r;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    final bool passed = HistoryScreenStateAccess.passed(r);
    final String? task = r.body['task'] as String?;
    final TaskKind? kind = TaskKind.values
        .where((TaskKind k) => k.name == task)
        .firstOrNull;
    final int ms = (r.body['durationMs'] as int?) ?? 0;
    final bool ok = r.integrity == RecordIntegrity.ok;
    return Card(
      key: Key('record-${r.index}'),
      child: ListTile(
        leading: Text(passed ? '✓' : '✕',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: passed ? colors.success : colors.danger)),
        title: Text(kind == null ? 'Test #${r.index}' : taskInfo(kind).title),
        subtitle: Text('${_date((r.body['startedAt'] as String?) ?? '')} · '
            '${(ms / 1000).toStringAsFixed(1).replaceAll('.', ',')} s'),
        trailing: Icon(ok ? Icons.lock : Icons.warning_amber,
            color: ok ? colors.success : colors.danger,
            semanticLabel: ok ? 'Mühürlü' : 'Bütünlük bozuk'),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (BuildContext context) => RecordViewScreen(record: r),
        )),
      ),
    );
  }
}

/// Small static access so the tile and the screen agree on "passed".
abstract final class HistoryScreenStateAccess {
  static bool passed(StoredRecord r) =>
      ((r.body['decision'] as Map<String, Object?>?)?['passed'] as bool?) ??
      false;
}

/// A sealed record, read-only (S6 from history), with sharing.
class RecordViewScreen extends StatelessWidget {
  const RecordViewScreen({super.key, required this.record});

  final StoredRecord record;

  Future<void> _share() async {
    final Directory tmp = await Directory.systemTemp.createTemp('cdtp_share_');
    final File json = File('${tmp.path}/test-${record.index}.json');
    await json.writeAsString(prettyJson(<String, Object?>{
      'body': record.body,
      'hash': record.hash,
    }));
    final File txt = File('${tmp.path}/test-${record.index}.txt');
    await txt.writeAsString(reportText(record));
    await SharePlus.instance.share(ShareParams(
      files: <XFile>[
        XFile(txt.path),
        XFile(json.path),
        if (record.videoFile != null) XFile(record.videoFile!.path),
      ],
      subject: 'CDTP test #${record.index}',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final bool passed = HistoryScreenStateAccess.passed(record);
    final bool ok = record.integrity == RecordIntegrity.ok;
    final List<Object?> criteria =
        (record.body['criteria'] as List<Object?>?) ?? const <Object?>[];
    return Scaffold(
      appBar: AppBar(
        title: Text('Test #${record.index}'),
        actions: <Widget>[
          IconButton(
            key: const Key('shareRecord'),
            tooltip: 'Paylaş',
            icon: const Icon(Icons.share),
            onPressed: _share,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: passed ? colors.success : colors.danger,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(passed ? '✓ GEÇTİ' : '✕ KALDI',
                  style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 32,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            Text(
              ok
                  ? '🔒 Kayıt mühürlü · SHA-256 ${record.hash.substring(0, 4)}…'
                      '${record.hash.substring(record.hash.length - 4)} · '
                      'Doğrulandı ✓'
                  : '⚠ Bütünlük bozuk (${record.problem ?? '?'})',
              key: const Key('recordSeal'),
              style: TextStyle(
                  color: ok ? colors.success : colors.danger,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            for (final Object? c in criteria)
              if (c is Map<String, Object?>)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${_mark(c['status'] as String?)} ${c['name']} '
                    '[${c['tag']}] · ${c['measured'] ?? '—'}'
                    '${c['threshold'] == null ? '' : ' · eşik ${c['threshold']}'}',
                  ),
                ),
          ],
        ),
      ),
    );
  }

  static String _mark(String? status) => switch (status) {
        'met' => '✓',
        'failed' => '✕',
        'unmeasurable' => '?',
        _ => 'i',
      };
}

/// Plain-text report for sharing (the PDF version needs an embedded font
/// with Turkish letters and comes later).
String reportText(StoredRecord r) {
  final StringBuffer b = StringBuffer()
    ..writeln('CDTP test raporu #${r.index}')
    ..writeln('Görev: ${r.body['task']}  Yön: ${r.body['direction'] ?? '-'}')
    ..writeln('Başlangıç: ${r.body['startedAt']}  Süre: ${r.body['durationMs']} ms')
    ..writeln('Karar: ${HistoryScreenStateAccess.passed(r) ? 'GEÇTİ' : 'KALDI'}')
    ..writeln('Gerekçe: ${((r.body['decision'] as Map<String, Object?>?)?['reasons'] as List<Object?>?)?.join('; ') ?? ''}')
    ..writeln('SHA-256: ${r.hash}')
    ..writeln('Bütünlük: ${r.integrity == RecordIntegrity.ok ? 'doğrulandı' : 'BOZUK (${r.problem})'}')
    ..writeln()
    ..writeln('Kriterler:');
  for (final Object? c in (r.body['criteria'] as List<Object?>?) ?? const <Object?>[]) {
    if (c is Map<String, Object?>) {
      b.writeln('- ${c['name']} [${c['tag']}] ${c['status']}: '
          '${c['measured'] ?? '—'} (eşik ${c['threshold'] ?? '—'})'
          '${c['note'] == null ? '' : ' – ${c['note']}'}');
    }
  }
  return b.toString();
}
