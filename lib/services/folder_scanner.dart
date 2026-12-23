import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../core/constants.dart';
import '../models/scan_options.dart';
import '../models/scan_progress.dart';
import '../models/search_hit.dart';
import '../utils/match_analyzer.dart';
import 'text_extractors/extractor_registry.dart';

class FolderScanner {
  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _sendPort;
  StreamController<ScanProgress>? _events;

  Stream<ScanProgress> scan(ScanOptions options) async* {
    await cancel();
    _receivePort = ReceivePort();
    _events = StreamController<ScanProgress>();

    _receivePort!.listen((message) {
      if (message is SendPort) {
        _sendPort = message;
        _sendPort!.send({
          'cmd': 'start',
          'rootPath': options.rootPath,
          'query': options.query,
          'enabledExtensions': options.enabledExtensions.toList(),
          'caseSensitive': options.caseSensitive,
          'exact': options.exact,
          'includeHidden': options.includeHidden,
        });
        return;
      }
      if (message is Map) {
        final type = message['type'] as String?;
        if (type == 'progress' || type == 'done') {
          _events?.add(_progressFromMap(message));
          if (type == 'done') {
            _events?.close();
          }
        } else if (type == 'error') {
          _events?.add(
            ScanProgress(
              phase: ScanPhase.error,
              message: message['message'] as String? ?? 'Scan failed',
            ),
          );
          _events?.close();
        } else if (type == 'cancelled') {
          _events?.add(
            const ScanProgress(
              phase: ScanPhase.cancelled,
              message: 'Cancelled',
            ),
          );
          _events?.close();
        }
      }
    });

    _isolate = await Isolate.spawn(
      _scanIsolateEntry,
      _receivePort!.sendPort,
      debugName: 'folder-scanner',
    );

    yield* _events!.stream;
  }

  Future<void> cancel() async {
    _sendPort?.send({'cmd': 'cancel'});
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _receivePort?.close();
    _receivePort = null;
    _sendPort = null;
    if (_events != null && !_events!.isClosed) {
      await _events!.close();
    }
    _events = null;
  }
}

void _scanIsolateEntry(SendPort mainSendPort) {
  final port = ReceivePort();
  mainSendPort.send(port.sendPort);
  var cancelled = false;

  port.listen((message) async {
    if (message is! Map) return;
    final cmd = message['cmd'] as String?;
    if (cmd == 'cancel') {
      cancelled = true;
      return;
    }
    if (cmd != 'start') return;

    final options = ScanOptions(
      rootPath: message['rootPath'] as String,
      query: message['query'] as String,
      enabledExtensions: (message['enabledExtensions'] as List).cast<String>().toSet(),
      caseSensitive: message['caseSensitive'] as bool? ?? false,
      exact: message['exact'] as bool? ?? false,
      includeHidden: message['includeHidden'] as bool? ?? false,
    );

    try {
      await _runScan(options, mainSendPort, () => cancelled);
    } catch (e) {
      mainSendPort.send({'type': 'error', 'message': e.toString()});
    }
  });
}

Future<void> _runScan(
  ScanOptions options,
  SendPort send,
  bool Function() isCancelled,
) async {
  final registry = ExtractorRegistry();
  final hits = <SearchHit>[];
  var scanned = 0;
  var matched = 0;
  var skipped = 0;

  void emit({required ScanPhase phase, String current = '', String message = ''}) {
    send.send({
      'type': phase == ScanPhase.done
          ? 'done'
          : phase == ScanPhase.cancelled
              ? 'cancelled'
              : 'progress',
      'phase': phase.name,
      'filesScanned': scanned,
      'filesMatched': matched,
      'filesSkipped': skipped,
      'currentPath': current,
      'message': message,
      'hits': hits
          .map(
            (h) => {
              'path': h.path,
              'extension': h.extension,
              'matchCount': h.matchCount,
              'snippets': h.snippets,
              'modifiedMs': h.modifiedMs,
              'sizeBytes': h.sizeBytes,
              'error': h.error,
            },
          )
          .toList(),
    });
  }

  emit(phase: ScanPhase.scanning);

  final root = Directory(options.rootPath);
  if (!await root.exists()) {
    send.send({'type': 'error', 'message': 'Folder does not exist'});
    return;
  }

  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (isCancelled()) {
      emit(phase: ScanPhase.cancelled, message: 'Cancelled');
      return;
    }
    if (entity is! File) continue;

    final path = entity.path;
    final segments = p.split(path);
    final hiddenBlocked = !options.includeHidden &&
        segments.any((s) => s.startsWith('.') && s != '.' && s != '..');
    if (hiddenBlocked) continue;
    if (segments.any(AppConstants.ignoreDirNames.contains)) continue;

    final ext = p.extension(path).toLowerCase();
    if (!options.enabledExtensions.contains(ext)) continue;

    final extractor = registry.forExtension(ext);
    if (extractor == null) {
      skipped++;
      continue;
    }

    scanned++;
    if (scanned % 5 == 0 || scanned == 1) {
      emit(phase: ScanPhase.scanning, current: path);
    }

    try {
      final text = await extractor.extract(path);
      final analysis = analyzeMatches(
        text,
        options.query,
        caseSensitive: options.caseSensitive,
        exact: options.exact,
      );
      if (analysis.count > 0) {
        final stat = await entity.stat();
        matched++;
        hits.add(
          SearchHit(
            path: path,
            extension: ext,
            matchCount: analysis.count,
            snippets: analysis.snippets,
            modifiedMs: stat.modified.millisecondsSinceEpoch,
            sizeBytes: stat.size,
          ),
        );
        emit(phase: ScanPhase.scanning, current: path);
      }
    } catch (_) {
      skipped++;
    }
  }

  final matchedHits = hits.where((h) => h.matchCount > 0).toList();
  hits
    ..clear()
    ..addAll(matchedHits);

  emit(phase: ScanPhase.done, message: 'Done');
}

ScanProgress _progressFromMap(Map message) {
  final hitsRaw = (message['hits'] as List?) ?? const [];
  final hits = hitsRaw.map((e) {
    final m = Map<String, dynamic>.from(e as Map);
    return SearchHit(
      path: m['path'] as String,
      extension: m['extension'] as String,
      matchCount: m['matchCount'] as int,
      snippets: (m['snippets'] as List).cast<String>(),
      modifiedMs: m['modifiedMs'] as int,
      sizeBytes: m['sizeBytes'] as int,
      error: m['error'] as String?,
    );
  }).toList();

  return ScanProgress(
    phase: ScanPhase.values.byName(message['phase'] as String),
    filesScanned: message['filesScanned'] as int? ?? 0,
    filesMatched: message['filesMatched'] as int? ?? 0,
    filesSkipped: message['filesSkipped'] as int? ?? 0,
    currentPath: message['currentPath'] as String? ?? '',
    message: message['message'] as String? ?? '',
    hits: hits,
  );
}
