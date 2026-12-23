class AppConstants {
  // Keep in sync with pubspec.yaml version (before the +build).
  static const version = '1.0.5';
  static const appName = 'Multi-File Search by LixTools - v$version';
  static const appId = 'com.multifilesearch.multi_file_search';
  static const windowTitle = appName;
  static const productName = 'Multi-File Search';
  static const displayVersion = version;

  static const ignoreDirNames = {
    '.git',
    '.svn',
    '.hg',
    'node_modules',
    '.dart_tool',
    'build',
    '__pycache__',
    '.idea',
    '.vscode',
    'vendor',
  };

  static const maxSnippetLength = 120;
  static const maxSnippetsPerFile = 3;
}
