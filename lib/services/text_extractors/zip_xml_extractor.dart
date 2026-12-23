import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'extractor.dart';

class DocxExtractor implements TextExtractor {
  @override
  bool supports(String extension) => extension == '.docx';

  @override
  Future<String> extract(String path) => _extractZipText(
        path,
        (name) =>
            name == 'word/document.xml' ||
            name.startsWith('word/header') ||
            name.startsWith('word/footer'),
      );
}

class XlsxExtractor implements TextExtractor {
  @override
  bool supports(String extension) => extension == '.xlsx';

  @override
  Future<String> extract(String path) => _extractZipText(
        path,
        (name) =>
            name == 'xl/sharedStrings.xml' ||
            (name.startsWith('xl/worksheets/') && name.endsWith('.xml')),
      );
}

class OdfExtractor implements TextExtractor {
  @override
  bool supports(String extension) => extension == '.odt' || extension == '.ods';

  @override
  Future<String> extract(String path) =>
      _extractZipText(path, (name) => name == 'content.xml');
}

class EpubExtractor implements TextExtractor {
  @override
  bool supports(String extension) => extension == '.epub';

  @override
  Future<String> extract(String path) => _extractZipText(
        path,
        (name) {
          final lower = name.toLowerCase();
          return lower.endsWith('.xhtml') ||
              lower.endsWith('.html') ||
              lower.endsWith('.htm') ||
              lower.endsWith('.xml');
        },
      );
}

Future<String> _extractZipText(
  String path,
  bool Function(String name) match,
) async {
  final raw = await File(path).readAsBytes();
  final archive = ZipDecoder().decodeBytes(raw, verify: false);
  final buffer = StringBuffer();

  for (final file in archive.files) {
    if (!file.isFile) continue;
    final name = file.name.replaceAll('\\', '/');
    if (!match(name)) continue;
    final content = utf8.decode(file.content as List<int>, allowMalformed: true);
    buffer.writeln(_toPlain(content));
  }
  return buffer.toString();
}

String _toPlain(String xmlOrHtml) {
  try {
    return XmlDocument.parse(xmlOrHtml).innerText;
  } catch (_) {
    return xmlOrHtml.replaceAll(RegExp(r'<[^>]+>'), ' ');
  }
}
