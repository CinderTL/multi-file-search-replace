# Multi-File Search

Cross-platform desktop app (Linux, Windows, macOS) built with Flutter. Search extractable text across many file types in a folder, filter by type, replace in plain/Office files, and export CSV/TXT/PDF reports.

## Features

- Open a folder from the UI or pass a folder path as a CLI argument
- Search `.txt`, `.md`, `.html`, `.json`, Office (`.docx`, `.odt`, `.xlsx`, `.ods`), PDF (copyable text), EPUB, and more
- Filter by type groups or individual extensions; select individual result rows
- Sort results by name (default), matches, file type, date modified, or size
- Replace in plain/web + DOCX/XLSX/ODT/ODS (PDF/EPUB are search-only)
- Optional `.bak` backups before replace
- Export reports as CSV, TXT, or PDF
- Light / Dark / System themes
- Shell integration installer (app menu + folder context actions)

## Run

```bash
flutter pub get
flutter run -d linux
# or: flutter run -d windows / flutter run -d macos
```

Open a folder from the CLI:

```bash
flutter run -d linux -- /path/to/folder
# release binary:
./build/linux/x64/release/bundle/multi_file_search /path/to/folder
```

## Build

```bash
flutter build linux
flutter build windows
flutter build macos   # requires macOS
```

### Linux `.deb` (double-click / Software Install)

```bash
./scripts/build_deb.sh
```

Output: `dist/multi-file-search_<version>-<build>_amd64.deb`

Install by double-clicking the `.deb`, or:

```bash
sudo apt install ./dist/multi-file-search_*.deb
```

## Shell integration

In the app, click **Add to Right Click Menu**, or:

- **Linux:** `scripts/install_linux_integration.sh /path/to/multi_file_search`
- **Windows:** use the in-app installer, or edit `packaging/windows/context_menu.reg`
- **macOS:** see `packaging/macos/README.md`

## Tests

```bash
flutter test
```

## Notes

- PDF/EPUB: search and report only (no replace in v1)
- Old binary `.doc` / `.xls` are not supported (OOXML/ODF only)
- Ignored directories include `.git`, `node_modules`, `build`, etc.
