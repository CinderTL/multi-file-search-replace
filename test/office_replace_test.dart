import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/services/text_extractors/zip_xml_extractor.dart';
import 'package:multi_file_search/services/text_replacers/office_replacer.dart';

ArchiveFile _xmlFile(String name, String xml) {
  final bytes = utf8.encode(xml);
  return ArchiveFile(name, bytes.length, bytes);
}

Future<File> _writeMinimalDocx(Directory dir) async {
  final archive = Archive()
    ..addFile(
      _xmlFile(
        '[Content_Types].xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>''',
      ),
    )
    ..addFile(
      _xmlFile(
        'word/document.xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body><w:p><w:r><w:t>Hello ALPHA world</w:t></w:r></w:p></w:body>
</w:document>''',
      ),
    );

  final bytes = ZipEncoder().encode(archive);
  final file = File('${dir.path}/sample.docx');
  await file.writeAsBytes(bytes);
  return file;
}

void main() {
  test('docx extract and replace', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-docx-');
    final file = await _writeMinimalDocx(dir);

    final text = await DocxExtractor().extract(file.path);
    expect(text, contains('ALPHA'));

    final count = await OfficeReplacer().replace(
      path: file.path,
      query: 'ALPHA',
      replacement: 'BETA',
      caseSensitive: true,
    );
    expect(count, greaterThan(0));

    final after = await DocxExtractor().extract(file.path);
    expect(after, contains('BETA'));
    expect(after, isNot(contains('ALPHA')));

    await dir.delete(recursive: true);
  });
}
