#!/usr/bin/env bash
# Install / refresh Linux right-click menu + desktop entry for Multi-File Search.
# Usage: ./scripts/install_linux_integration.sh /absolute/path/to/multi_file_search

set -euo pipefail

EXE="${1:-}"
if [[ -z "$EXE" ]]; then
  echo "Usage: $0 /path/to/multi_file_search"
  exit 1
fi

if [[ ! -x "$EXE" ]]; then
  echo "Executable not found or not executable: $EXE"
  exit 1
fi

ICON_SRC=""
EXE_DIR="$(dirname "$EXE")"
for candidate in \
  "$EXE_DIR/multi-file-search.png" \
  "$EXE_DIR/data/flutter_assets/assets/app_icon.png" \
  "/usr/share/icons/hicolor/256x256/apps/multi-file-search.png"
do
  if [[ -f "$candidate" ]]; then
    ICON_SRC="$candidate"
    break
  fi
done

if [[ -z "$ICON_SRC" ]]; then
  echo "No icon found next to the app."
  exit 1
fi

HICOLOR="${HOME}/.local/share/icons/hicolor"
for size in 16 32 48 64 128 256 512; do
  DEST_DIR="${HICOLOR}/${size}x${size}/apps"
  mkdir -p "$DEST_DIR"
  cp "$ICON_SRC" "${DEST_DIR}/multi-file-search.png"
done
ICON_PATH="${HICOLOR}/48x48/apps/multi-file-search.png"
gtk-update-icon-cache -f -t "$HICOLOR" 2>/dev/null || true

# Prefer packaged launcher when available
if [[ -x /usr/bin/multi-file-search ]]; then
  LAUNCH="multi-file-search"
else
  LAUNCH="\"$EXE\""
  # Unquoted if no spaces (Dolphin rejects quoted Exec paths)
  if [[ "$EXE" != *" "* ]]; then
    LAUNCH="$EXE"
  fi
fi

# Remove old entries first
rm -f "${HOME}/.local/share/applications/multi-file-search.desktop"
rm -f "${HOME}/.local/share/nautilus/scripts/Search with Multi-File Search"
rm -f "${HOME}/.local/share/kio/servicemenus/multi-file-search.desktop"
rm -f "${HOME}/.local/share/kservices5/ServiceMenus/multi-file-search.desktop"
rm -f "${HOME}/.local/share/plasma/servicemenus/multi-file-search.desktop"

# Only create a user applications entry if the packaged one is missing
if [[ ! -f /usr/share/applications/com.multifilesearch.multi_file_search.desktop ]] && \
   [[ ! -f /usr/share/applications/multi-file-search.desktop ]]; then
  APPS_DIR="${HOME}/.local/share/applications"
  mkdir -p "$APPS_DIR"
  cat > "${APPS_DIR}/com.multifilesearch.multi_file_search.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Multi-File Search by LixTools
Comment=Search and replace text across files in a folder
Exec=$LAUNCH %U
Icon=$ICON_PATH
Terminal=false
Categories=Utility;
MimeType=inode/directory;
StartupNotify=true
StartupWMClass=com.multifilesearch.multi_file_search
Keywords=search;replace;files;text;
EOF
  update-desktop-database "$APPS_DIR" 2>/dev/null || true
fi

SERVICE_BODY="[Desktop Entry]
Type=Service
ServiceTypes=inode/directory
MimeType=inode/directory;
Actions=searchMfs
X-KDE-Priority=TopLevel
Icon=$ICON_PATH

[Desktop Action searchMfs]
Name=Search with Multi-File Search
Icon=$ICON_PATH
Exec=$LAUNCH %f
"

for dir in \
  "${HOME}/.local/share/kio/servicemenus" \
  "${HOME}/.local/share/kservices5/ServiceMenus" \
  "${HOME}/.local/share/plasma/servicemenus"
do
  mkdir -p "$dir"
  printf '%s\n' "$SERVICE_BODY" > "${dir}/multi-file-search.desktop"
  # Plasma 6 requires service-menu .desktop files to be executable
  chmod +x "${dir}/multi-file-search.desktop"
done

NAUTILUS_DIR="${HOME}/.local/share/nautilus/scripts"
mkdir -p "$NAUTILUS_DIR"
SCRIPT="${NAUTILUS_DIR}/Search with Multi-File Search"
cat > "$SCRIPT" <<EOF
#!/bin/bash
TARGET="\${1:-\$NAUTILUS_SCRIPT_SELECTED_FILE_PATHS}"
TARGET=\$(echo "\$TARGET" | head -n 1)
if [ -f "\$TARGET" ]; then TARGET=\$(dirname "\$TARGET"); fi
"$EXE" "\$TARGET"
EOF
chmod +x "$SCRIPT"

update-desktop-database "$APPS_DIR" 2>/dev/null || true
kbuildsycoca6 >/dev/null 2>&1 || kbuildsycoca5 >/dev/null 2>&1 || true

echo "Right-click menu refreshed with icon at: $ICON_PATH"
echo "You can also use Add to Right Click Menu from the app UI."
