import '../../models/file_type_group.dart';
import 'extractor.dart';
import 'pdf_extractor.dart';
import 'plain_extractor.dart';
import 'zip_xml_extractor.dart';

class ExtractorRegistry {
  ExtractorRegistry()
      : _specialized = [
          DocxExtractor(),
          XlsxExtractor(),
          OdfExtractor(),
          EpubExtractor(),
          PdfExtractor(),
        ],
        _plain = PlainTextExtractor();

  final List<TextExtractor> _specialized;
  final PlainTextExtractor _plain;

  TextExtractor? forExtension(String extension) {
    for (final extractor in _specialized) {
      if (extractor.supports(extension)) return extractor;
    }
    final group = FileTypeGroup.byExtension[extension];
    if (group == null) return null;
    if (group.id == FileTypeGroupId.plain || group.id == FileTypeGroupId.web) {
      return _plain;
    }
    return null;
  }
}
