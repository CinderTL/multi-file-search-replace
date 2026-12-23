import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Helpers to install / refresh folder context-menu entries.
class PlatformIntegration {
  static const _iconName = 'multi-file-search';
  static const _menuLabel = 'Search with Multi-File Search';

  static Future<String> install() async {
    if (Platform.isLinux) {
      return _installLinux();
    }
    if (Platform.isWindows) {
      return _installWindows();
    }
    if (Platform.isMacOS) {
      return _installMacos();
    }
    return 'Unsupported platform';
  }

  static Future<void> _deleteIfExists(String path) async {
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return;
    if (type == FileSystemEntityType.directory) {
      await Directory(path).delete(recursive: true);
    } else {
      await File(path).delete();
    }
  }

  /// Copies the app icon into the user icon theme and returns a usable icon path.
  static Future<String> _installUserIcon(String home) async {
    final sizes = [16, 32, 48, 64, 128, 256, 512];
    final hicolor = p.join(home, '.local', 'share', 'icons', 'hicolor');
    final source = await _resolveIconSource();

    String? primaryPath;
    for (final size in sizes) {
      final dir = Directory(p.join(hicolor, '${size}x$size', 'apps'));
      await dir.create(recursive: true);
      final dest = p.join(dir.path, '$_iconName.png');
      await File(source).copy(dest);
      if (size == 48 || size == 256) {
        primaryPath ??= dest;
      }
    }

    // Flat fallback some menus resolve more easily
    final flatDir = Directory(p.join(home, '.local', 'share', 'icons'));
    await flatDir.create(recursive: true);
    final flat = p.join(flatDir.path, '$_iconName.png');
    await File(source).copy(flat);
    primaryPath ??= flat;

    await Process.run('gtk-update-icon-cache', [
      '-f',
      '-t',
      hicolor,
    ]).catchError((_) => ProcessResult(0, 0, '', ''));

    return primaryPath;
  }

  static Future<String> _resolveIconSource() async {
    final exe = Platform.resolvedExecutable;
    final exeDir = p.dirname(exe);
    final candidates = <String>[
      p.join(exeDir, 'multi-file-search.png'),
      p.join(exeDir, 'data', 'flutter_assets', 'assets', 'app_icon.png'),
      '/usr/share/icons/hicolor/256x256/apps/$_iconName.png',
      '/usr/share/icons/hicolor/128x128/apps/$_iconName.png',
      '/usr/share/pixmaps/$_iconName.png',
    ];
    for (final path in candidates) {
      if (await File(path).exists()) return path;
    }

    // Last resort: extract from Flutter asset bundle into a temp file.
    try {
      final data = await rootBundle.load('assets/app_icon.png');
      final temp = File(
        p.join(Directory.systemTemp.path, '$_iconName-app-icon.png'),
      );
      await temp.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      return temp.path;
    } catch (_) {
      throw StateError(
        'Could not find app icon. Reinstall the app or rebuild the package.',
      );
    }
  }

  static Future<String> _resolveLaunchCommand(String resolvedExe) async {
    // Prefer the packaged PATH wrapper — works from Dolphin/KDE service menus.
    const packaged = '/usr/bin/multi-file-search';
    if (await File(packaged).exists()) {
      return 'multi-file-search';
    }
    // Desktop Entry Exec: only quote when the path contains spaces.
    // Quoted absolute paths often make Dolphin show
    // "You are not authorized to execute this file."
    if (resolvedExe.contains(' ')) {
      return '"$resolvedExe"';
    }
    return resolvedExe;
  }

  static Future<String> _installLinux() async {
    final exe = Platform.resolvedExecutable;
    final launch = await _resolveLaunchCommand(exe);
    final home = Platform.environment['HOME'] ?? '';
    if (home.isEmpty) return 'HOME not set';

    // Remove previous entries so a re-click refreshes icon + paths.
    final stalePaths = <String>[
      p.join(home, '.local', 'share', 'applications', 'multi-file-search.desktop'),
      p.join(home, '.local', 'share', 'applications',
          'com.multifilesearch.multi_file_search.desktop'),
      p.join(home, '.local', 'share', 'nautilus', 'scripts', _menuLabel),
      p.join(home, '.local', 'share', 'kio', 'servicemenus', 'multi-file-search.desktop'),
      p.join(home, '.local', 'share', 'kservices5', 'ServiceMenus', 'multi-file-search.desktop'),
      p.join(home, '.local', 'share', 'kserviceMenus', 'multi-file-search.desktop'),
      p.join(home, '.local', 'share', 'plasma', 'servicemenus', 'multi-file-search.desktop'),
    ];
    for (final path in stalePaths) {
      await _deleteIfExists(path);
    }

    final iconPath = await _installUserIcon(home);

    // Do NOT write a user applications .desktop when the .deb already
    // installed one — a local copy shadows /usr/share and can hide the app
    // from the KDE menu (especially if it points at a debug build).
    final systemDesktop = File(
      '/usr/share/applications/com.multifilesearch.multi_file_search.desktop',
    );
    final systemDesktopLegacy =
        File('/usr/share/applications/multi-file-search.desktop');
    if (!await systemDesktop.exists() && !await systemDesktopLegacy.exists()) {
      final appsDir =
          Directory(p.join(home, '.local', 'share', 'applications'));
      await appsDir.create(recursive: true);
      final desktopPath = p.join(
        appsDir.path,
        'com.multifilesearch.multi_file_search.desktop',
      );
      final desktop = '''
[Desktop Entry]
Type=Application
Name=Multi-File Search by LixTools
Comment=Search and replace text across files in a folder
Exec=$launch %U
Icon=$iconPath
Terminal=false
Categories=Utility;
MimeType=inode/directory;
StartupNotify=true
StartupWMClass=com.multifilesearch.multi_file_search
Keywords=search;replace;files;text;
''';
      await File(desktopPath).writeAsString(desktop);
      await Process.run('update-desktop-database', [appsDir.path])
          .catchError((_) => ProcessResult(0, 0, '', ''));
    }

    // Nautilus script (Scripts menu; icons are limited there)
    final nautilusDir =
        Directory(p.join(home, '.local', 'share', 'nautilus', 'scripts'));
    await nautilusDir.create(recursive: true);
    final scriptPath = p.join(nautilusDir.path, _menuLabel);
    final script = '''
#!/bin/bash
TARGET="\${1:-\$NAUTILUS_SCRIPT_SELECTED_FILE_PATHS}"
TARGET=\$(echo "\$TARGET" | head -n 1)
if [ -f "\$TARGET" ]; then TARGET=\$(dirname "\$TARGET"); fi
$launch "\$TARGET"
''';
    await File(scriptPath).writeAsString(script);
    await Process.run('chmod', ['+x', scriptPath]);

    // Dolphin / KDE service menus
    // Important: do not wrap Exec in quotes unless the path has spaces.
    final serviceBody = '''
[Desktop Entry]
Type=Service
ServiceTypes=inode/directory
MimeType=inode/directory;
Actions=searchMfs
X-KDE-Priority=TopLevel
Icon=$iconPath

[Desktop Action searchMfs]
Name=$_menuLabel
Icon=$iconPath
Exec=$launch %f
''';

    final serviceDirs = <String>[
      p.join(home, '.local', 'share', 'kio', 'servicemenus'),
      p.join(home, '.local', 'share', 'kservices5', 'ServiceMenus'),
      p.join(home, '.local', 'share', 'plasma', 'servicemenus'),
    ];
    for (final dirPath in serviceDirs) {
      final dir = Directory(dirPath);
      await dir.create(recursive: true);
      final serviceFile = File(p.join(dirPath, 'multi-file-search.desktop'));
      await serviceFile.writeAsString(serviceBody);
      // Plasma 6 / Dolphin requires service-menu .desktop files to be executable
      // or it shows: "You are not authorized to execute this file."
      await Process.run('chmod', ['+x', serviceFile.path]);
    }

    await Process.run('update-desktop-database', [
      p.join(home, '.local', 'share', 'applications'),
    ]).catchError((_) => ProcessResult(0, 0, '', ''));
    // Refresh KDE service menu / app menu cache when available
    for (final cmd in ['kbuildsycoca6', 'kbuildsycoca5', 'kbuildsycoca']) {
      final result = await Process.run(cmd, const ['--noincremental']);
      if (result.exitCode == 0) break;
    }

    return 'Right-click menu updated with icon. '
        'If the icon does not appear yet, open a new Dolphin window or log out/in once.';
  }

  static Future<String> _installWindows() async {
    final exe = Platform.resolvedExecutable.replaceAll('/', '\\');
    // Prefer .ico next to the exe if present; otherwise the exe itself.
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final icoCandidate = p.join(exeDir, 'data', 'app_icon.ico');
    final icon = (await File(icoCandidate).exists())
        ? icoCandidate.replaceAll('/', '\\')
        : exe;

    // Remove old keys first, then rewrite.
    await Process.run('reg', [
      'delete',
      r'HKCU\Software\Classes\Directory\shell\MultiFileSearch',
      '/f',
    ]).catchError((_) => ProcessResult(0, 0, '', ''));
    await Process.run('reg', [
      'delete',
      r'HKCU\Software\Classes\Directory\Background\shell\MultiFileSearch',
      '/f',
    ]).catchError((_) => ProcessResult(0, 0, '', ''));

    final reg = '''
Windows Registry Editor Version 5.00

[HKEY_CURRENT_USER\\Software\\Classes\\Directory\\shell\\MultiFileSearch]
@="$_menuLabel"
"Icon"="$icon"

[HKEY_CURRENT_USER\\Software\\Classes\\Directory\\shell\\MultiFileSearch\\command]
@="\\"$exe\\" \\"%1\\""

[HKEY_CURRENT_USER\\Software\\Classes\\Directory\\Background\\shell\\MultiFileSearch]
@="$_menuLabel"
"Icon"="$icon"

[HKEY_CURRENT_USER\\Software\\Classes\\Directory\\Background\\shell\\MultiFileSearch\\command]
@="\\"$exe\\" \\"%V\\""
''';
    final temp = File(
      p.join(Directory.systemTemp.path, 'multi-file-search-context.reg'),
    );
    await temp.writeAsString(reg);
    final result = await Process.run('reg', ['import', temp.path]);
    if (result.exitCode != 0) {
      return 'Wrote ${temp.path}. Import it manually if needed.\n${result.stderr}';
    }
    return 'Right-click menu updated with icon.';
  }

  static Future<String> _installMacos() async {
    final exe = Platform.resolvedExecutable;
    final home = Platform.environment['HOME'] ?? '';
    final services = Directory(p.join(home, 'Library', 'Services'));
    await services.create(recursive: true);
    final workflow = p.join(services.path, '$_menuLabel.command');
    await _deleteIfExists(workflow);
    final script = '''
#!/bin/bash
"$exe" "\$@"
''';
    await File(workflow).writeAsString(script);
    await Process.run('chmod', ['+x', workflow]);
    return 'Updated Services helper. Finder may need a relaunch to refresh.';
  }
}
