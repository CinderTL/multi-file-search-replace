import 'dart:io';

/// Returns a folder path passed on the CLI, if any.
String? folderFromArgs(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('-')) continue;
    final entity = Directory(arg);
    if (entity.existsSync()) {
      return entity.absolute.path;
    }
    final file = File(arg);
    if (file.existsSync()) {
      return file.parent.absolute.path;
    }
  }
  return null;
}
