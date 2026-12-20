import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'record_codec.dart';

/// Integrity of a stored record.
enum RecordIntegrity { ok, broken }

/// A record as read back from the device.
class StoredRecord {
  const StoredRecord({
    required this.index,
    required this.body,
    required this.hash,
    required this.integrity,
    this.videoFile,
    this.problem,
  });

  final int index;

  /// The sealed content (see [RecordStore.seal]).
  final Map<String, Object?> body;
  final String hash;
  final RecordIntegrity integrity;
  final File? videoFile;

  /// Why the integrity check failed (Turkish), if it did.
  final String? problem;
}

/// Where finished tests are sealed (MD-11); tests use a memory sink.
abstract interface class RecordSink {
  Future<StoredRecord> seal(Map<String, Object?> content, {String? videoPath});

  /// All records, checked (S7, MD-12).
  Future<List<StoredRecord>> readAll();
}

/// Append-only store of sealed test records (ADR-004, MD-11).
///
/// Each record is `records/NNNN.json` = `{"body": …, "hash": sha256}` with
/// the video copied to `records/NNNN.mp4`. The body holds the video's
/// SHA-256 and the previous record's hash, so records form a chain: a
/// change to any record or video, or a removed record, is found by
/// [readAll]. There is no API to change a record.
class RecordStore implements RecordSink {
  RecordStore(this._root);

  /// Directory of the app's files; the store uses `<root>/records`.
  final Future<Directory> Function() _root;

  static final String genesis = '0' * 64;

  Future<Directory> _dir() async {
    final Directory d = Directory('${(await _root()).path}/records');
    if (!d.existsSync()) {
      await d.create(recursive: true);
    }
    return d;
  }

  static String _name(int i) => i.toString().padLeft(4, '0');

  /// Seals [content] (and the video at [videoPath], if any) as the next
  /// record. Returns the stored record. Throws when the files cannot be
  /// written (the caller reports "kayıt üretilemedi", O3).
  @override
  Future<StoredRecord> seal(
    Map<String, Object?> content, {
    String? videoPath,
  }) async {
    final Directory dir = await _dir();
    final List<StoredRecord> existing = await readAll();
    final int index = existing.isEmpty ? 1 : existing.last.index + 1;
    final String prev = existing.isEmpty ? genesis : existing.last.hash;
    File? video;
    String? videoHash;
    if (videoPath != null) {
      final File src = File(videoPath);
      video = await src.copy('${dir.path}/${_name(index)}.mp4');
      videoHash = await _fileHash(video);
    }
    final Map<String, Object?> body = <String, Object?>{
      ...content,
      'index': index,
      'prevHash': prev,
      'video': videoHash == null
          ? null
          : <String, Object?>{
              'file': '${_name(index)}.mp4',
              'sha256': videoHash,
            },
    };
    final String hash = recordHash(body);
    final File json = File('${dir.path}/${_name(index)}.json');
    await json.writeAsString(
        canonicalJson(<String, Object?>{'body': body, 'hash': hash}),
        flush: true);
    return StoredRecord(
      index: index,
      body: body,
      hash: hash,
      integrity: RecordIntegrity.ok,
      videoFile: video,
    );
  }

  /// All records in order, each checked: its own hash, its video's hash
  /// and the link to the previous record.
  @override
  Future<List<StoredRecord>> readAll() async {
    final Directory dir = await _dir();
    final List<File> files = <File>[
      for (final FileSystemEntity e in dir.listSync())
        if (e is File && e.path.endsWith('.json')) e,
    ]..sort((File a, File b) => a.path.compareTo(b.path));
    final List<StoredRecord> out = <StoredRecord>[];
    String prev = genesis;
    for (final File f in files) {
      final Map<String, Object?>? raw = decodeRecord(await f.readAsString());
      final Object? body = raw?['body'];
      final Object? hash = raw?['hash'];
      final String name = f.uri.pathSegments.last;
      final int index = int.tryParse(name.split('.').first) ?? 0;
      if (body is! Map<String, Object?> || hash is! String) {
        out.add(StoredRecord(
          index: index,
          body: const <String, Object?>{},
          hash: '',
          integrity: RecordIntegrity.broken,
          problem: 'kayıt okunamadı',
        ));
        prev = '';
        continue;
      }
      String? problem;
      if (recordHash(body) != hash) {
        problem = 'kayıt değiştirilmiş';
      } else if (body['prevHash'] != prev) {
        problem = 'kayıt zinciri kopuk';
      }
      File? video;
      final Object? v = body['video'];
      if (problem == null && v is Map<String, Object?>) {
        video = File('${dir.path}/${v['file']}');
        if (!video.existsSync()) {
          problem = 'video bulunamadı';
        } else if (await _fileHash(video) != v['sha256']) {
          problem = 'video değiştirilmiş';
        }
      }
      out.add(StoredRecord(
        index: index,
        body: body,
        hash: hash,
        integrity: problem == null ? RecordIntegrity.ok : RecordIntegrity.broken,
        videoFile: video,
        problem: problem,
      ));
      prev = hash;
    }
    return out;
  }

  static Future<String> _fileHash(File f) async {
    final Digest d = await sha256.bind(f.openRead()).first;
    return d.toString();
  }
}
