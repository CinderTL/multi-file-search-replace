import 'dart:convert';
import 'dart:io';

import 'extractor.dart';

class PlainTextExtractor implements TextExtractor {
  @override
  bool supports(String extension) {
    // Used as fallback for text-like formats registered in groups.
    return true;
  }

  @override
  Future<String> extract(String path) async {
    final bytes = await File(path).readAsBytes();
    return decodeBytes(bytes);
  }

  static String decodeBytes(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return latin1.decode(bytes, allowInvalid: true);
    }
  }
}
