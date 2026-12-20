import 'package:cdtp_app/data/record/record_codec.dart';
import 'package:cdtp_app/data/record/record_store.dart';

/// In-memory [RecordSink] for widget tests (no file system).
class MemoryRecords implements RecordSink {
  final List<StoredRecord> records = <StoredRecord>[];

  @override
  Future<StoredRecord> seal(Map<String, Object?> content,
      {String? videoPath}) async {
    final int index = records.length + 1;
    final Map<String, Object?> body = <String, Object?>{
      ...content,
      'index': index,
      'prevHash': records.isEmpty ? RecordStore.genesis : records.last.hash,
    };
    final StoredRecord r = StoredRecord(
      index: index,
      body: body,
      hash: recordHash(body),
      integrity: RecordIntegrity.ok,
    );
    records.add(r);
    return r;
  }

  @override
  Future<List<StoredRecord>> readAll() async => List<StoredRecord>.of(records);
}
