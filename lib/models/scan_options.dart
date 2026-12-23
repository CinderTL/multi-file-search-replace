class ScanOptions {
  const ScanOptions({
    required this.rootPath,
    required this.query,
    required this.enabledExtensions,
    this.caseSensitive = false,
    this.exact = false,
    this.includeHidden = false,
  });

  final String rootPath;
  final String query;
  final Set<String> enabledExtensions;
  final bool caseSensitive;
  final bool exact;
  final bool includeHidden;
}
