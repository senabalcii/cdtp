import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Canonical JSON for sealed test records (ADR-004, MD-11): object keys
/// sorted at every level, no extra whitespace, so the same record always
/// gives the same bytes and the same SHA-256.
String canonicalJson(Object? value) => jsonEncode(_sorted(value));

Object? _sorted(Object? v) {
  if (v is Map) {
    final List<String> keys = <String>[for (final Object? k in v.keys) '$k']
      ..sort();
    return <String, Object?>{for (final String k in keys) k: _sorted(v[k])};
  }
  if (v is List) {
    return <Object?>[for (final Object? e in v) _sorted(e)];
  }
  return v;
}

/// Hex SHA-256 of [bytes].
String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

/// Hex SHA-256 of the canonical JSON of [value].
String recordHash(Object? value) => sha256Hex(utf8.encode(canonicalJson(value)));

/// Parses a stored record file; null when it is not valid JSON object.
Map<String, Object?>? decodeRecord(String text) {
  try {
    final Object? v = jsonDecode(text);
    return v is Map<String, Object?> ? v : null;
  } catch (_) {
    return null;
  }
}

/// Pretty JSON for export (MD-12).
String prettyJson(Object? value) =>
    const JsonEncoder.withIndent('  ').convert(_sorted(value));
