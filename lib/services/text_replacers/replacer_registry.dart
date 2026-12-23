import '../../models/file_type_group.dart';
import 'office_replacer.dart';
import 'plain_replacer.dart';
import 'replacer.dart';

class ReplacerRegistry {
  ReplacerRegistry()
      : _office = OfficeReplacer(),
        _plain = PlainTextReplacer();

  final OfficeReplacer _office;
  final PlainTextReplacer _plain;

  TextReplacer? forExtension(String extension) {
    if (_office.supports(extension)) return _office;
    final group = FileTypeGroup.byExtension[extension];
    if (group == null || !group.canReplace) return null;
    if (group.id == FileTypeGroupId.plain || group.id == FileTypeGroupId.web) {
      return _plain;
    }
    return null;
  }
}
