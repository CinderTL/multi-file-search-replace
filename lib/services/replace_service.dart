import 'dart:io';

import '../models/replace_result.dart';
import '../models/search_hit.dart';
import 'text_replacers/replacer_registry.dart';

class ReplaceService {
  ReplaceService({ReplacerRegistry? registry})
      : _registry = registry ?? ReplacerRegistry();

  final ReplacerRegistry _registry;

  Future<List<ReplaceFileResult>> replaceSelected({
    required List<SearchHit> hits,
    required Set<String> selectedPaths,
    required String query,
    required String replacement,
    required bool caseSensitive,
    bool exact = false,
    required bool createBackup,
  }) async {
    final results = <ReplaceFileResult>[];

    for (final hit in hits) {
      if (!selectedPaths.contains(hit.path)) continue;
      final ext = hit.extension.toLowerCase();
      final replacer = _registry.forExtension(ext);
      if (replacer == null) {
        results.add(
          ReplaceFileResult(
            path: hit.path,
            status: ReplaceStatus.skipped,
            message: 'Replace not supported for $ext',
          ),
        );
        continue;
      }

      try {
        if (createBackup) {
          final backupPath = '${hit.path}.bak';
          await File(hit.path).copy(backupPath);
        }
        final count = await replacer.replace(
          path: hit.path,
          query: query,
          replacement: replacement,
          caseSensitive: caseSensitive,
          exact: exact,
        );
        results.add(
          ReplaceFileResult(
            path: hit.path,
            status: ReplaceStatus.replaced,
            replacements: count,
            message: count == 0 ? 'No replacements written' : null,
          ),
        );
      } catch (e) {
        results.add(
          ReplaceFileResult(
            path: hit.path,
            status: ReplaceStatus.failed,
            message: e.toString(),
          ),
        );
      }
    }
    return results;
  }
}
