import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/constants.dart';
import '../models/replace_result.dart';
import '../models/replacement_job.dart';
import '../utils/match_analyzer.dart';
import 'text_extractors/extractor_registry.dart';
import 'text_replacers/replacer_registry.dart';

class BatchJobService {
  BatchJobService({
    ExtractorRegistry? extractors,
    ReplacerRegistry? replacers,
  })  : _extractors = extractors ?? ExtractorRegistry(),
        _replacers = replacers ?? ReplacerRegistry();

  final ExtractorRegistry _extractors;
  final ReplacerRegistry _replacers;

  Future<List<RulePreview>> preview({
    required String rootPath,
    required List<ReplacementRule> rules,
    required Set<String> enabledExtensions,
    required bool caseSensitive,
  }) {
    return _previewFiles(
      rootPath: rootPath,
      rules: rules,
      enabledExtensions: enabledExtensions,
      caseSensitive: caseSensitive,
      extractors: _extractors,
    );
  }

  Future<List<ReplaceFileResult>> apply({
    required List<RulePreview> previews,
    required bool caseSensitive,
    required bool createBackup,
  }) async {
    final selected = [
      for (final preview in previews)
        if (preview.selected) preview,
    ];
    final ordered = ReplacementJob(
      rules: [for (final preview in selected) preview.rule],
    ).orderedForApply();
    final paths = <String>{
      for (final preview in selected) ...preview.paths,
    };

    final results = <ReplaceFileResult>[];
    for (final path in paths) {
      final ext = p.extension(path).toLowerCase();
      final replacer = _replacers.forExtension(ext);
      if (replacer == null) {
        results.add(
          ReplaceFileResult(
            path: path,
            status: ReplaceStatus.skipped,
            message: 'Replace not supported for $ext',
          ),
        );
        continue;
      }

      try {
        if (createBackup) {
          await File(path).copy('$path.bak');
        }
        var total = 0;
        for (final rule in ordered) {
          total += await replacer.replace(
            path: path,
            query: rule.find,
            replacement: rule.replace,
            caseSensitive: caseSensitive,
            exact: rule.exact,
          );
        }
        results.add(
          ReplaceFileResult(
            path: path,
            status: ReplaceStatus.replaced,
            replacements: total,
            message: total == 0 ? 'No replacements written' : null,
          ),
        );
      } catch (e) {
        results.add(
          ReplaceFileResult(
            path: path,
            status: ReplaceStatus.failed,
            message: e.toString(),
          ),
        );
      }
    }
    return results;
  }
}

Future<List<RulePreview>> _previewFiles({
  required String rootPath,
  required List<ReplacementRule> rules,
  required Set<String> enabledExtensions,
  required bool caseSensitive,
  ExtractorRegistry? extractors,
}) async {
  final registry = extractors ?? ExtractorRegistry();
  final counts = List<int>.filled(rules.length, 0);
  final files = List<Set<String>>.generate(rules.length, (_) => <String>{});

  final root = Directory(rootPath);
  if (!await root.exists()) {
    throw FileSystemException('Folder does not exist', rootPath);
  }

  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final path = entity.path;
    final segments = p.split(path);
    final hiddenBlocked = segments.any(
      (s) => s.startsWith('.') && s != '.' && s != '..',
    );
    if (hiddenBlocked) continue;
    if (segments.any(AppConstants.ignoreDirNames.contains)) continue;

    final ext = p.extension(path).toLowerCase();
    if (!enabledExtensions.contains(ext)) continue;
    final extractor = registry.forExtension(ext);
    if (extractor == null) continue;

    try {
      final text = await extractor.extract(path);
      for (var i = 0; i < rules.length; i++) {
        final analysis = analyzeMatches(
          text,
          rules[i].find,
          caseSensitive: caseSensitive,
          exact: rules[i].exact,
        );
        if (analysis.count > 0) {
          counts[i] += analysis.count;
          files[i].add(path);
        }
      }
    } catch (_) {
      continue;
    }
  }

  return [
    for (var i = 0; i < rules.length; i++)
      RulePreview(
        rule: rules[i],
        matchCount: counts[i],
        fileCount: files[i].length,
        paths: files[i].toList()..sort(),
      ),
  ];
}
