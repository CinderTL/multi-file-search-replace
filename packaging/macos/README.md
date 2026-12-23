# macOS integration notes

## Open a folder
- Drag a folder onto the app icon, or
- Run from Terminal: `open -a Multi-File\ Search /path/to/folder` (after naming the .app), or
- Pass a path as a launch argument

## Finder helper
The in-app **Install shell integration** button writes an executable helper under:

`~/Library/Services/Search with Multi-File Search.command`

You can also create an Automator Quick Action:
1. Automator → Quick Action
2. Workflow receives: **folders** in **Finder**
3. Action: **Run Shell Script** with `pass input as arguments`
4. Script body: `/path/to/Multi-File Search.app/Contents/MacOS/multi_file_search "$@"`

## Build
Requires a Mac:

```bash
flutter build macos
```
