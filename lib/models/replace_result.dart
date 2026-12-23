enum ReplaceStatus { replaced, skipped, failed }

class ReplaceFileResult {
  const ReplaceFileResult({
    required this.path,
    required this.status,
    this.message,
    this.replacements = 0,
  });

  final String path;
  final ReplaceStatus status;
  final String? message;
  final int replacements;
}
