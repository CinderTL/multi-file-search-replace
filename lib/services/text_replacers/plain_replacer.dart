import 'dart:convert';
import 'dart:io';

import '../../utils/match_analyzer.dart';
import '../text_extractors/plain_extractor.dart';
import 'replacer.dart';

class PlainTextReplacer implements TextReplacer {
  @override
  bool supports(String extension) => true;

  @override
  Future<int> replace({
    required String path,
    required String query,
    required String replacement,
    required bool caseSensitive,
    bool exact = false,
  }) async {
    final file = File(path);
    final bytes = await file.readAsBytes();
    final usedUtf8 = _isValidUtf8(bytes);
    final text = PlainTextExtractor.decodeBytes(bytes);
    final result = _replaceAll(
      text,
      query,
      replacement,
      caseSensitive,
      exact: exact,
    );
    if (result.count == 0) return 0;

    if (usedUtf8) {
      await file.writeAsString(result.text, encoding: utf8, flush: true);
    } else {
      await file.writeAsBytes(latin1.encode(result.text), flush: true);
    }
    return result.count;
  }

  static bool _isValidUtf8(List<int> bytes) {
    try {
      utf8.decode(bytes);
      return true;
    } catch (_) {
      return false;
    }
  }
}

class _ReplaceOutcome {
  const _ReplaceOutcome(this.text, this.count);
  final String text;
  final int count;
}

_ReplaceOutcome _replaceAll(
  String source,
  String query,
  String replacement,
  bool caseSensitive, {
  bool exact = false,
}) {
  if (query.isEmpty) return _ReplaceOutcome(source, 0);

  final ranges = <({int start, int end})>[];
  forEachMatch(
    source,
    query,
    caseSensitive: caseSensitive,
    exact: exact,
    onMatch: (start, end) => ranges.add((start: start, end: end)),
  );
  if (ranges.isEmpty) return _ReplaceOutcome(source, 0);

  final buf = StringBuffer();
  var cursor = 0;
  for (final range in ranges) {
    buf.write(source.substring(cursor, range.start));
    buf.write(replacement);
    cursor = range.end;
  }
  buf.write(source.substring(cursor));
  return _ReplaceOutcome(buf.toString(), ranges.length);
}

/// Shared helper for office replacers.
({String text, int count}) replaceInString(
  String source,
  String query,
  String replacement,
  bool caseSensitive, {
  bool exact = false,
}) {
  final outcome = _replaceAll(
    source,
    query,
    replacement,
    caseSensitive,
    exact: exact,
  );
  return (text: outcome.text, count: outcome.count);
}
