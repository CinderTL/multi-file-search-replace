abstract class TextReplacer {
  bool supports(String extension);

  /// Returns number of replacements performed.
  Future<int> replace({
    required String path,
    required String query,
    required String replacement,
    required bool caseSensitive,
    bool exact = false,
  });
}
