import '../core/constants.dart';

final _wordChar = RegExp(r'[\p{L}\p{N}_]', unicode: true);

bool isWordCharAt(String text, int index) {
  if (index < 0 || index >= text.length) return false;
  return _wordChar.hasMatch(text[index]);
}

/// True when [query] at [start] is not glued to a longer word.
bool isExactOccurrence(String text, int start, int length) {
  if (start < 0 || length < 0 || start + length > text.length) return false;
  return !isWordCharAt(text, start - 1) && !isWordCharAt(text, start + length);
}

void forEachMatch(
  String text,
  String query, {
  bool caseSensitive = false,
  bool exact = false,
  required void Function(int start, int end) onMatch,
}) {
  if (query.isEmpty || text.isEmpty) return;
  final hay = caseSensitive ? text : text.toLowerCase();
  final needle = caseSensitive ? query : query.toLowerCase();
  var start = 0;
  while (true) {
    final i = hay.indexOf(needle, start);
    if (i < 0) break;
    final end = i + needle.length;
    if (!exact || isExactOccurrence(text, i, needle.length)) {
      onMatch(i, end);
    }
    start = i + needle.length;
  }
}

({int count, List<String> snippets}) analyzeMatches(
  String text,
  String query, {
  bool caseSensitive = false,
  bool exact = false,
}) {
  if (query.isEmpty || text.isEmpty) {
    return (count: 0, snippets: const []);
  }

  var count = 0;
  final indices = <int>[];
  forEachMatch(
    text,
    query,
    caseSensitive: caseSensitive,
    exact: exact,
    onMatch: (start, end) {
      count++;
      if (indices.length < AppConstants.maxSnippetsPerFile) {
        indices.add(start);
      }
    },
  );

  final snippets = <String>[];
  for (final i in indices) {
    final from = (i - 40).clamp(0, text.length);
    final to = (i + query.length + 40).clamp(0, text.length);
    var snippet = text.substring(from, to).replaceAll(RegExp(r'\s+'), ' ');
    if (snippet.length > AppConstants.maxSnippetLength) {
      snippet = '${snippet.substring(0, AppConstants.maxSnippetLength)}…';
    }
    if (from > 0) snippet = '…$snippet';
    if (to < text.length) snippet = '$snippet…';
    snippets.add(snippet);
  }

  return (count: count, snippets: snippets);
}
