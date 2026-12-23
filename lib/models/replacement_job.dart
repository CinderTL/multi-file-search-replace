import 'dart:convert';

class ReplacementRule {
  const ReplacementRule({
    required this.find,
    required this.replace,
    this.exact = true,
  });

  final String find;
  final String replace;
  final bool exact;
}

class RulePreview {
  const RulePreview({
    required this.rule,
    required this.matchCount,
    required this.fileCount,
    required this.paths,
    this.selected = true,
  });

  final ReplacementRule rule;
  final int matchCount;
  final int fileCount;
  final List<String> paths;
  final bool selected;

  RulePreview copyWith({bool? selected}) {
    return RulePreview(
      rule: rule,
      matchCount: matchCount,
      fileCount: fileCount,
      paths: paths,
      selected: selected ?? this.selected,
    );
  }
}

class ReplacementJob {
  const ReplacementJob({required this.rules});

  final List<ReplacementRule> rules;

  /// Longer finds first so a short term cannot consume a longer one.
  List<ReplacementRule> orderedForApply() {
    final indexed = [
      for (var i = 0; i < rules.length; i++) (index: i, rule: rules[i]),
    ];
    indexed.sort((a, b) {
      final byLength = b.rule.find.length.compareTo(a.rule.find.length);
      if (byLength != 0) return byLength;
      return a.index.compareTo(b.index);
    });
    return [for (final item in indexed) item.rule];
  }

  static ReplacementJob parse(String source) {
    final text = _stripFences(source);
    if (text.isEmpty) {
      throw const FormatException('Replacement job is empty');
    }
    if (text.startsWith('{') || text.startsWith('[')) {
      return ReplacementJob(rules: _parseJson(text));
    }
    if (_looksLikeCsv(text)) {
      return ReplacementJob(rules: _parseCsv(text));
    }
    throw const FormatException(
      'Expected JSON or CSV with find,replace columns',
    );
  }

  static String _stripFences(String source) {
    var text = source.trim();
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1).trim();
    }
    if (text.startsWith('```')) {
      final newline = text.indexOf('\n');
      if (newline >= 0) {
        text = text.substring(newline + 1);
      }
      if (text.endsWith('```')) {
        text = text.substring(0, text.length - 3);
      }
      text = text.trim();
    }
    return text;
  }

  static bool _looksLikeCsv(String text) {
    final first = text.split(RegExp(r'\r?\n')).first.toLowerCase();
    return first.contains('find') && first.contains('replace');
  }

  static List<ReplacementRule> _parseJson(String text) {
    final decoded = jsonDecode(text);
    final List<dynamic> raw;
    if (decoded is List) {
      raw = decoded;
    } else if (decoded is Map && decoded['replacements'] is List) {
      raw = decoded['replacements'] as List;
    } else {
      throw const FormatException(
        'JSON must be an array of objects or { "replacements": [...] }',
      );
    }
    if (raw.isEmpty) {
      throw const FormatException('No replacements in file');
    }
    return [
      for (var i = 0; i < raw.length; i++)
        _ruleFromMap(_asStringKeyedMap(raw[i], i), i),
    ];
  }

  static Map<String, dynamic> _asStringKeyedMap(dynamic value, int index) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    throw FormatException('Replacement ${index + 1} is not an object');
  }

  static ReplacementRule _ruleFromMap(Map<String, dynamic> map, int index) {
    final find = (map['find'] ?? '').toString();
    final replace = (map['replace'] ?? '').toString();
    return _validatedRule(
      find: find,
      replace: replace,
      exact: _parseExact(map['exact']),
      index: index,
    );
  }

  static List<ReplacementRule> _parseCsv(String text) {
    final lines = const LineSplitter()
        .convert(text)
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      throw const FormatException('CSV is empty');
    }
    final header = _parseCsvLine(lines.first)
        .map((h) => h.trim().toLowerCase())
        .toList();
    final findIdx = header.indexOf('find');
    final replaceIdx = header.indexOf('replace');
    final exactIdx = header.indexOf('exact');
    if (findIdx < 0 || replaceIdx < 0) {
      throw const FormatException('CSV header must include find and replace');
    }
    final rules = <ReplacementRule>[];
    for (var i = 1; i < lines.length; i++) {
      final fields = _parseCsvLine(lines[i]);
      final find = findIdx < fields.length ? fields[findIdx] : '';
      final replace = replaceIdx < fields.length ? fields[replaceIdx] : '';
      final exactRaw =
          exactIdx >= 0 && exactIdx < fields.length ? fields[exactIdx] : null;
      rules.add(
        _validatedRule(
          find: find,
          replace: replace,
          exact: _parseExact(exactRaw),
          index: i - 1,
        ),
      );
    }
    if (rules.isEmpty) {
      throw const FormatException('No replacements in file');
    }
    return rules;
  }

  static ReplacementRule _validatedRule({
    required String find,
    required String replace,
    required bool exact,
    required int index,
  }) {
    final trimmedFind = find.trim();
    if (trimmedFind.isEmpty) {
      throw FormatException('Replacement ${index + 1} is missing find');
    }
    return ReplacementRule(
      find: trimmedFind,
      replace: replace,
      exact: exact,
    );
  }

  static bool _parseExact(dynamic value) {
    if (value == null) return true;
    if (value is bool) return value;
    final raw = value.toString().trim().toLowerCase();
    if (raw.isEmpty) return true;
    if (raw == 'true' || raw == '1' || raw == 'yes') return true;
    if (raw == 'false' || raw == '0' || raw == 'no') return false;
    throw FormatException('exact must be true or false, got "$value"');
  }

  static List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (inQuotes) {
        if (c == '"') {
          if (i + 1 < line.length && line[i + 1] == '"') {
            buf.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          buf.write(c);
        }
      } else if (c == '"') {
        inQuotes = true;
      } else if (c == ',') {
        fields.add(buf.toString());
        buf.clear();
      } else {
        buf.write(c);
      }
    }
    fields.add(buf.toString());
    return fields;
  }
}
