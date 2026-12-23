enum FileTypeGroupId {
  plain,
  web,
  word,
  spreadsheet,
  pdf,
  ebook,
}

class FileTypeGroup {
  const FileTypeGroup({
    required this.id,
    required this.label,
    required this.extensions,
    required this.canReplace,
  });

  final FileTypeGroupId id;
  final String label;
  final Set<String> extensions;
  final bool canReplace;

  static const all = <FileTypeGroup>[
    FileTypeGroup(
      id: FileTypeGroupId.plain,
      label: 'Plain / code',
      extensions: {
        '.txt',
        '.md',
        '.markdown',
        '.csv',
        '.tsv',
        '.json',
        '.xml',
        '.log',
        '.yml',
        '.yaml',
        '.ini',
        '.cfg',
        '.conf',
        '.dart',
        '.py',
        '.rs',
        '.go',
        '.java',
        '.kt',
        '.c',
        '.h',
        '.cpp',
        '.cs',
        '.rb',
        '.sh',
        '.bat',
        '.ps1',
        '.sql',
        '.toml',
        '.env',
      },
      canReplace: true,
    ),
    FileTypeGroup(
      id: FileTypeGroupId.web,
      label: 'Web',
      extensions: {
        '.html',
        '.htm',
        '.xhtml',
        '.css',
        '.js',
        '.mjs',
        '.ts',
        '.tsx',
        '.jsx',
        '.php',
        '.asp',
        '.aspx',
        '.jsp',
        '.vue',
        '.svelte',
      },
      canReplace: true,
    ),
    FileTypeGroup(
      id: FileTypeGroupId.word,
      label: 'Word-like',
      extensions: {'.docx', '.odt'},
      canReplace: true,
    ),
    FileTypeGroup(
      id: FileTypeGroupId.spreadsheet,
      label: 'Spreadsheet',
      extensions: {'.xlsx', '.ods'},
      canReplace: true,
    ),
    FileTypeGroup(
      id: FileTypeGroupId.pdf,
      label: 'PDF',
      extensions: {'.pdf'},
      canReplace: false,
    ),
    FileTypeGroup(
      id: FileTypeGroupId.ebook,
      label: 'Ebook',
      extensions: {'.epub'},
      canReplace: false,
    ),
  ];

  static final Map<String, FileTypeGroup> byExtension = {
    for (final group in all)
      for (final ext in group.extensions) ext: group,
  };

  static FileTypeGroup? groupForPath(String path) {
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot < 0) return null;
    return byExtension[lower.substring(dot)];
  }

  static bool canReplacePath(String path) {
    final group = groupForPath(path);
    return group?.canReplace ?? false;
  }

  static Set<String> allExtensions() {
    return {for (final g in all) ...g.extensions};
  }
}
