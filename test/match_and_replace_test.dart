import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/services/text_extractors/plain_extractor.dart';
import 'package:multi_file_search/services/text_replacers/plain_replacer.dart';
import 'package:multi_file_search/utils/match_analyzer.dart';

void main() {
  test('analyzeMatches counts case-insensitive hits', () {
    final result = analyzeMatches('Alpha ALPHA alpha', 'alpha');
    expect(result.count, 3);
    expect(result.snippets, isNotEmpty);
  });

  test('analyzeMatches respects case sensitivity', () {
    final result = analyzeMatches(
      'Alpha ALPHA alpha',
      'alpha',
      caseSensitive: true,
    );
    expect(result.count, 1);
  });

  test('plain extractor reads fixture', () async {
    final path = 'test/fixtures/sample.txt';
    final text = await PlainTextExtractor().extract(path);
    expect(text, contains('ALPHA'));
  });

  test('plain replacer replaces and can restore via rewrite', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-');
    final file = File('${dir.path}/demo.txt');
    await file.writeAsString('one ALPHA two ALPHA three');

    final count = await PlainTextReplacer().replace(
      path: file.path,
      query: 'ALPHA',
      replacement: 'BETA',
      caseSensitive: true,
    );
    expect(count, 2);
    expect(await file.readAsString(), 'one BETA two BETA three');

    await dir.delete(recursive: true);
  });

  test('exact match skips a find that continues as a longer word', () {
    const text = 'Class: Medic\nClass: Medical Apprentice';
    final loose = analyzeMatches(text, 'Class: Medic');
    expect(loose.count, 2);

    final exact = analyzeMatches(text, 'Class: Medic', exact: true);
    expect(exact.count, 1);
  });

  test('exact replace does not glue the replacement onto a longer term', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-');
    final file = File('${dir.path}/glossary.txt');
    await file.writeAsString('Class: Medic\nClass: Medical Apprentice');

    final count = await PlainTextReplacer().replace(
      path: file.path,
      query: 'Class: Medic',
      replacement: 'Class: Medical Apprentice',
      caseSensitive: true,
      exact: true,
    );
    expect(count, 1);
    expect(
      await file.readAsString(),
      'Class: Medical Apprentice\nClass: Medical Apprentice',
    );

    await dir.delete(recursive: true);
  });
}
