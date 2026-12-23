import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/models/replacement_job.dart';

void main() {
  test('parses JSON object with one find per row', () {
    const source = '''
{
  "version": 1,
  "replacements": [
    {"find": "Class: Medic", "replace": "Class: Medical Apprentice", "exact": true},
    {"find": "Gao Qing", "replace": "Gao Chen", "exact": false}
  ]
}
''';
    final job = ReplacementJob.parse(source);
    expect(job.rules, hasLength(2));
    expect(job.rules[0].find, 'Class: Medic');
    expect(job.rules[0].replace, 'Class: Medical Apprentice');
    expect(job.rules[0].exact, isTrue);
    expect(job.rules[1].exact, isFalse);
  });

  test('parses a JSON array and defaults exact to true', () {
    const source = '''
[
  {"find": "constable", "replace": "constable"}
]
''';
    final job = ReplacementJob.parse(source);
    expect(job.rules.single.find, 'constable');
    expect(job.rules.single.replace, 'constable');
    expect(job.rules.single.exact, isTrue);
  });

  test('parses CSV with header and quoted commas', () {
    const source = '''
find,replace,exact
Class: Medic,Class: Medical Apprentice,true
"Scarlet Gold","Red Gold",true
"a,b","c,d",false
''';
    final job = ReplacementJob.parse(source);
    expect(job.rules, hasLength(3));
    expect(job.rules[0].find, 'Class: Medic');
    expect(job.rules[1].find, 'Scarlet Gold');
    expect(job.rules[1].replace, 'Red Gold');
    expect(job.rules[2].find, 'a,b');
    expect(job.rules[2].replace, 'c,d');
    expect(job.rules[2].exact, isFalse);
  });

  test('rejects empty find', () {
    expect(
      () => ReplacementJob.parse('{"replacements":[{"find":"","replace":"x"}]}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('strips markdown fences from LLM output', () {
    const source = '''
```json
[{"find": "Gao Qing", "replace": "Gao Chen"}]
```
''';
    final job = ReplacementJob.parse(source);
    expect(job.rules.single.find, 'Gao Qing');
  });

  test('rejects prose that is not JSON or CSV', () {
    expect(
      () => ReplacementJob.parse('Class: Medic --> Class: Medical Apprentice'),
      throwsA(isA<FormatException>()),
    );
  });

  test('orders rules by longest find first', () {
    final job = ReplacementJob.parse('''
[
  {"find": "Medic", "replace": "Healer"},
  {"find": "Class: Medic", "replace": "Class: Medical Apprentice"},
  {"find": "Med", "replace": "X"}
]
''');
    final ordered = job.orderedForApply();
    expect(ordered.map((r) => r.find).toList(), [
      'Class: Medic',
      'Medic',
      'Med',
    ]);
  });
}
