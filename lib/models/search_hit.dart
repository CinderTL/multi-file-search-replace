class SearchHit {
  const SearchHit({
    required this.path,
    required this.extension,
    required this.matchCount,
    required this.snippets,
    this.modifiedMs = 0,
    this.sizeBytes = 0,
    this.error,
  });

  final String path;
  final String extension;
  final int matchCount;
  final List<String> snippets;

  /// Last-modified time in milliseconds since epoch, as of the scan.
  final int modifiedMs;
  final int sizeBytes;
  final String? error;

  bool get hasMatches => matchCount > 0;
}
