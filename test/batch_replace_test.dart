import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/models/file_type_group.dart';
import 'package:multi_file_search/models/replacement_job.dart';
import 'package:multi_file_search/services/batch_job_service.dart';

void main() {
  test('preview counts exact hits per rule', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-batch-');
    await File('${dir.path}/ch1.txt').writeAsString(
      'Class: Medic\nClass: Medical Apprentice\nGao Qing\n',
    );

    final job = ReplacementJob.parse('''
[
  {"find": "Class: Medic", "replace": "Class: Medical Apprentice", "exact": true},
  {"find": "Gao Qing", "replace": "Gao Chen", "exact": true},
  {"find": "missing term", "replace": "x", "exact": true}
]
''');
    final previews = await BatchJobService().preview(
      rootPath: dir.path,
      rules: job.rules,
      enabledExtensions: FileTypeGroup.allExtensions(),
      caseSensitive: false,
    );

    expect(previews[0].matchCount, 1);
    expect(previews[0].fileCount, 1);
    expect(previews[1].matchCount, 1);
    expect(previews[2].matchCount, 0);

    await dir.delete(recursive: true);
  });

  test('apply uses longest find first and exact match', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-batch-');
    final file = File('${dir.path}/ch1.txt');
    await file.writeAsString(
      'Class: Medic\nClass: Medical Apprentice\nMedic kit\n',
    );

    final job = ReplacementJob.parse('''
[
  {"find": "Medic", "replace": "Healer", "exact": true},
  {"find": "Class: Medic", "replace": "Class: Medical Apprentice", "exact": true}
]
''');
    final service = BatchJobService();
    final previews = await service.preview(
      rootPath: dir.path,
      rules: job.rules,
      enabledExtensions: FileTypeGroup.allExtensions(),
      caseSensitive: true,
    );
    final results = await service.apply(
      previews: previews,
      caseSensitive: true,
      createBackup: true,
    );

    expect(results, isNotEmpty);
    expect(
      await file.readAsString(),
      'Class: Medical Apprentice\nClass: Medical Apprentice\nHealer kit\n',
    );
    expect(await File('${file.path}.bak').exists(), isTrue);

    await dir.delete(recursive: true);
  });

  test('apply skips unchecked rules', () async {
    final dir = await Directory.systemTemp.createTemp('mfs-batch-');
    final file = File('${dir.path}/ch1.txt');
    await file.writeAsString('Gao Qing and Fang Qingqing\n');

    final job = ReplacementJob.parse('''
[
  {"find": "Gao Qing", "replace": "Gao Chen", "exact": true},
  {"find": "Fang Qingqing", "replace": "Fang Qingyang", "exact": true}
]
''');
    final service = BatchJobService();
    final previews = await service.preview(
      rootPath: dir.path,
      rules: job.rules,
      enabledExtensions: FileTypeGroup.allExtensions(),
      caseSensitive: true,
    );
    await service.apply(
      previews: [
        previews[0],
        previews[1].copyWith(selected: false),
      ],
      caseSensitive: true,
      createBackup: false,
    );

    expect(await file.readAsString(), 'Gao Chen and Fang Qingqing\n');

    await dir.delete(recursive: true);
  });
}
