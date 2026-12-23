import 'search_hit.dart';

enum ScanPhase { idle, scanning, replacing, done, cancelled, error }

class ScanProgress {
  const ScanProgress({
    this.phase = ScanPhase.idle,
    this.filesScanned = 0,
    this.filesMatched = 0,
    this.filesSkipped = 0,
    this.currentPath = '',
    this.message = '',
    this.hits = const [],
  });

  final ScanPhase phase;
  final int filesScanned;
  final int filesMatched;
  final int filesSkipped;
  final String currentPath;
  final String message;
  final List<SearchHit> hits;

  ScanProgress copyWith({
    ScanPhase? phase,
    int? filesScanned,
    int? filesMatched,
    int? filesSkipped,
    String? currentPath,
    String? message,
    List<SearchHit>? hits,
  }) {
    return ScanProgress(
      phase: phase ?? this.phase,
      filesScanned: filesScanned ?? this.filesScanned,
      filesMatched: filesMatched ?? this.filesMatched,
      filesSkipped: filesSkipped ?? this.filesSkipped,
      currentPath: currentPath ?? this.currentPath,
      message: message ?? this.message,
      hits: hits ?? this.hits,
    );
  }
}
