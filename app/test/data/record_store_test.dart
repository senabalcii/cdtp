import 'dart:io';

import 'package:cdtp_app/data/record/record_codec.dart';
import 'package:cdtp_app/data/record/record_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;
  late RecordStore store;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('cdtp_records_');
    store = RecordStore(() async => tmp);
  });

  tearDown(() {
    if (tmp.existsSync()) {
      tmp.deleteSync(recursive: true);
    }
  });

  File video(String name, String text) =>
      File('${tmp.path}/$name')..writeAsStringSync(text);

  test('canonical JSON does not depend on key order', () {
    expect(canonicalJson(<String, Object?>{'b': 1, 'a': <String, int>{'d': 1, 'c': 2}}),
        '{"a":{"c":2,"d":1},"b":1}');
    expect(recordHash(<String, Object?>{'x': 1, 'y': 2}),
        recordHash(<String, Object?>{'y': 2, 'x': 1}));
  });

  test('four tests in a row are sealed and chained (MD-11 criterion 4)',
      () async {
    for (int i = 1; i <= 4; i++) {
      final StoredRecord r = await store.seal(
          <String, Object?>{'task': 'integrated', 'n': i},
          videoPath: video('v$i.mp4', 'video $i').path);
      expect(r.index, i);
      expect(r.hash, hasLength(64));
    }
    final List<StoredRecord> all = await store.readAll();
    expect(all.map((StoredRecord r) => r.index), <int>[1, 2, 3, 4]);
    expect(all.every((StoredRecord r) => r.integrity == RecordIntegrity.ok),
        isTrue);
    expect(all.first.body['prevHash'], RecordStore.genesis);
    for (int i = 1; i < 4; i++) {
      expect(all[i].body['prevHash'], all[i - 1].hash);
    }
    expect(all[2].videoFile!.readAsStringSync(), 'video 3');
  });

  test('a changed record is reported as broken', () async {
    await store.seal(<String, Object?>{'passed': false});
    final File f = File('${tmp.path}/records/0001.json');
    f.writeAsStringSync(f.readAsStringSync().replaceAll('false', 'true'));
    final StoredRecord r = (await store.readAll()).single;
    expect(r.integrity, RecordIntegrity.broken);
    expect(r.problem, 'kayıt değiştirilmiş');
  });

  test('a changed or missing video is reported', () async {
    await store.seal(<String, Object?>{'n': 1},
        videoPath: video('a.mp4', 'aaaa').path);
    File('${tmp.path}/records/0001.mp4').writeAsStringSync('bbbb');
    expect((await store.readAll()).single.problem, 'video değiştirilmiş');
    File('${tmp.path}/records/0001.mp4').deleteSync();
    expect((await store.readAll()).single.problem, 'video bulunamadı');
  });

  test('a removed record breaks the chain after it', () async {
    for (int i = 1; i <= 3; i++) {
      await store.seal(<String, Object?>{'n': i});
    }
    File('${tmp.path}/records/0002.json').deleteSync();
    final List<StoredRecord> all = await store.readAll();
    expect(all.map((StoredRecord r) => r.integrity),
        <RecordIntegrity>[RecordIntegrity.ok, RecordIntegrity.broken]);
    expect(all.last.problem, 'kayıt zinciri kopuk');
  });

  test('an unreadable file is broken, not a crash', () async {
    await store.seal(<String, Object?>{'n': 1});
    File('${tmp.path}/records/0001.json').writeAsStringSync('{oops');
    expect((await store.readAll()).single.integrity, RecordIntegrity.broken);
  });
}
