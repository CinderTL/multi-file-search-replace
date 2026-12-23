import 'dart:io';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'extractor.dart';

class PdfExtractor implements TextExtractor {
  @override
  bool supports(String extension) => extension == '.pdf';

  @override
  Future<String> extract(String path) async {
    final bytes = await File(path).readAsBytes();
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      return extractor.extractText();
    } finally {
      document.dispose();
    }
  }
}
