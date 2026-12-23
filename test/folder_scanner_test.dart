import 'package:flutter_test/flutter_test.dart';
import 'package:multi_file_search/models/file_type_group.dart';
import 'package:multi_file_search/models/scan_options.dart';
import 'package:multi_file_search/models/scan_progress.dart';
import 'package:multi_file_search/services/folder_scanner.dart';

void main() {
  test('folder scanner finds ALPHA in fixtures', () async {
    final scanner = FolderScanner();
    final progress = await scanner
        .scan(
          ScanOptions(
            rootPath: 'test/fixtures',
            query: 'ALPHA',
            enabledExtensions: FileTypeGroup.allExtensions(),
            caseSensitive: false,
          ),
        )
        .last;

    expect(progress.phase, ScanPhase.done);
    expect(progress.filesMatched, greaterThanOrEqualTo(3));
    expect(progress.hits.any((h) => h.path.endsWith('sample.txt')), isTrue);
    expect(progress.hits.every((h) => h.sizeBytes > 0 && h.modifiedMs > 0), isTrue);
    expect(progress.hits.any((h) => h.path.endsWith('sample.json')), isTrue);
    expect(progress.hits.any((h) => h.path.endsWith('sample.html')), isTrue);
  });
}
