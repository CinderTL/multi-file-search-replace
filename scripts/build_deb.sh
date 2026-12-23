#!/usr/bin/env bash
# Build a double-clickable .deb for Multi-File Search (x86_64).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}' | cut -d'+' -f1)"
BUILD_NUM="$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}' | cut -d'+' -f2)"
ARCH="amd64"
PKG_NAME="multi-file-search"
DEB_DIR="$ROOT/build/deb/${PKG_NAME}_${VERSION}-${BUILD_NUM}_${ARCH}"
OUT_DIR="$ROOT/dist"
BUNDLE="$ROOT/build/linux/x64/release/bundle"

echo "==> Building Flutter Linux release..."
flutter build linux --release

echo "==> Assembling .deb tree at $DEB_DIR"
rm -rf "$DEB_DIR"
mkdir -p \
  "$DEB_DIR/DEBIAN" \
  "$DEB_DIR/usr/bin" \
  "$DEB_DIR/usr/lib/$PKG_NAME" \
  "$DEB_DIR/usr/share/applications" \
  "$DEB_DIR/usr/share/metainfo"

# App bundle
cp -a "$BUNDLE/." "$DEB_DIR/usr/lib/$PKG_NAME/"

# Launcher in PATH
cat > "$DEB_DIR/usr/bin/multi-file-search" <<'EOF'
#!/bin/bash
exec /usr/lib/multi-file-search/multi_file_search "$@"
EOF
chmod 755 "$DEB_DIR/usr/bin/multi-file-search"
chmod 755 "$DEB_DIR/usr/lib/$PKG_NAME/multi_file_search"

# Desktop entry — filename MUST match GTK APPLICATION_ID for Wayland/Plasma icons
cp "$ROOT/packaging/linux/com.multifilesearch.multi_file_search.desktop" \
  "$DEB_DIR/usr/share/applications/com.multifilesearch.multi_file_search.desktop"
# Compatibility symlink for older docs / habits
ln -sf com.multifilesearch.multi_file_search.desktop \
  "$DEB_DIR/usr/share/applications/multi-file-search.desktop"

# Icons
for size in 16 32 48 64 128 256 512; do
  src="$ROOT/linux/icons/hicolor/${size}x${size}/apps/multi-file-search.png"
  if [[ -f "$src" ]]; then
    dest="$DEB_DIR/usr/share/icons/hicolor/${size}x${size}/apps"
    mkdir -p "$dest"
    cp "$src" "$dest/multi-file-search.png"
  fi
done

# AppStream metadata (helps software centers)
cat > "$DEB_DIR/usr/share/metainfo/com.multifilesearch.multi_file_search.metainfo.xml" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop-application">
  <id>com.multifilesearch.multi_file_search</id>
  <name>Multi-File Search</name>
  <summary>Search and replace text across many file types</summary>
  <metadata_license>MIT</metadata_license>
  <project_license>Proprietary</project_license>
  <developer_name>LixTools</developer_name>
  <url type="homepage">https://www.lixtools.com</url>
  <description>
    <p>Search extractable text across plain, web, Office, PDF, and EPUB files in a folder. Replace in supported formats and export reports.</p>
  </description>
  <launchable type="desktop-id">com.multifilesearch.multi_file_search.desktop</launchable>
  <provides>
    <binary>multi-file-search</binary>
  </provides>
</component>
EOF

# Control file
INSTALLED_SIZE="$(du -sk "$DEB_DIR/usr" | awk '{print $1}')"
cat > "$DEB_DIR/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: ${VERSION}-${BUILD_NUM}
Section: utils
Priority: optional
Architecture: $ARCH
Installed-Size: $INSTALLED_SIZE
Depends: libgtk-3-0, libglib2.0-0, libblkid1
Maintainer: LixTools <support@lixtools.com>
Homepage: https://www.lixtools.com
Description: Multi-File Search
 Search and replace text across many file types in a folder.
 Supports plain text, web, Office documents, PDF (search), and EPUB (search).
EOF

# postinst to refresh icon/desktop caches when possible
cat > "$DEB_DIR/DEBIAN/postinst" <<'EOF'
#!/bin/bash
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
fi
# Drop stale user overrides / old desktop names that break Wayland icon matching
for f in \
  /home/*/.local/share/applications/multi-file-search.desktop \
  /home/*/.local/share/applications/com.multifilesearch.multi_file_search.desktop
do
  if [ -f "$f" ]; then
    rm -f "$f" || true
  fi
done
# Remove pre-1.0.4 desktop filename if present as a real file (not our symlink)
if [ -f /usr/share/applications/multi-file-search.desktop ] && \
   [ ! -L /usr/share/applications/multi-file-search.desktop ]; then
  rm -f /usr/share/applications/multi-file-search.desktop || true
fi
if command -v kbuildsycoca6 >/dev/null 2>&1; then
  # Best-effort; may no-op under sudo without user session dbus
  sudo -u "#${SUDO_UID:-1000}" kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
elif command -v kbuildsycoca5 >/dev/null 2>&1; then
  sudo -u "#${SUDO_UID:-1000}" kbuildsycoca5 --noincremental >/dev/null 2>&1 || true
fi
EOF
chmod 755 "$DEB_DIR/DEBIAN/postinst"

mkdir -p "$OUT_DIR"
DEB_FILE="$OUT_DIR/${PKG_NAME}_${VERSION}-${BUILD_NUM}_${ARCH}.deb"
echo "==> Building $DEB_FILE"
dpkg-deb --root-owner-group --build "$DEB_DIR" "$DEB_FILE"

echo "==> Done"
ls -lh "$DEB_FILE"
echo "Install with: double-click the .deb, or: sudo apt install ./$(basename "$DEB_FILE")"
