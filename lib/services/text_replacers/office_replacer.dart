import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import 'plain_replacer.dart';
import 'replacer.dart';

class OfficeReplacer implements TextReplacer {
  @override
  bool supports(String extension) =>
      extension == '.docx' ||
      extension == '.xlsx' ||
      extension == '.odt' ||
      extension == '.ods';

  @override
  Future<int> replace({
    required String path,
    required String query,
    required String replacement,
    required bool caseSensitive,
    bool exact = false,
  }) async {
    final ext = p.extension(path).toLowerCase();
    final bytes = await File(path).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes, verify: false);
    final out = Archive();
    var total = 0;

    for (final file in archive.files) {
      if (!file.isFile) {
        out.addFile(file);
        continue;
      }
      final name = file.name.replaceAll('\\', '/');
      final shouldEdit = _shouldEdit(ext, name);
      if (!shouldEdit) {
        out.addFile(file);
        continue;
      }

      final original =
          utf8.decode(file.content as List<int>, allowMalformed: true);
      final edited = _replaceXmlTextNodes(
        original,
        query,
        replacement,
        caseSensitive,
        exact: exact,
      );
      total += edited.count;
      final newBytes = utf8.encode(edited.xml);
      out.addFile(ArchiveFile(file.name, newBytes.length, newBytes));
    }

    if (total == 0) return 0;

    final encoded = ZipEncoder().encode(out);
    await File(path).writeAsBytes(encoded, flush: true);
    return total;
  }

  bool _shouldEdit(String ext, String name) {
    switch (ext) {
      case '.docx':
        return name == 'word/document.xml' ||
            name.startsWith('word/header') ||
            name.startsWith('word/footer');
      case '.xlsx':
        return name == 'xl/sharedStrings.xml' ||
            (name.startsWith('xl/worksheets/') && name.endsWith('.xml'));
      case '.odt':
      case '.ods':
        return name == 'content.xml';
      default:
        return false;
    }
  }

  ({String xml, int count}) _replaceXmlTextNodes(
    String xml,
    String query,
    String replacement,
    bool caseSensitive, {
    bool exact = false,
  }) {
    try {
      final doc = XmlDocument.parse(xml);
      var count = 0;
      for (final node in doc.descendants.whereType<XmlText>()) {
        final outcome = replaceInString(
          node.value,
          query,
          replacement,
          caseSensitive,
          exact: exact,
        );
        if (outcome.count > 0) {
          count += outcome.count;
          node.value = outcome.text;
        }
      }
      return (xml: doc.toXmlString(pretty: false), count: count);
    } catch (_) {
      // Fallback: string replace in raw XML (riskier but better than nothing)
      final outcome = replaceInString(
        xml,
        query,
        replacement,
        caseSensitive,
        exact: exact,
      );
      return (xml: outcome.text, count: outcome.count);
    }
  }
}
