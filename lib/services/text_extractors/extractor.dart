abstract class TextExtractor {
  bool supports(String extension);
  Future<String> extract(String path);
}
