#!/usr/bin/env bash
# Install / re-apply the mermaid v8.14 → v11 patch in 印象笔记 Mac client.
# Re-run after every 印象笔记 update (each update overwrites the bundle).
#
# Writes to the .app bundle. macOS 13+ may require granting your terminal
# "App Management" permission in System Settings > Privacy & Security. If
# direct cp fails, the script falls back to Finder via osascript (which
# bypasses App Management because Finder is system-level).

set -euo pipefail

APP_DIR="/Applications/印象笔记.app/Contents/Resources/common-markdown-mac"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ ! -d "$APP_DIR" ]]; then
  echo "ERROR: $APP_DIR not found." >&2
  echo "Is 印象笔记 installed in /Applications/? Bundle id should be com.yinxiang.Mac." >&2
  exit 1
fi

for f in mermaid.min.js mermaid-patch.js; do
  if [[ ! -f "$SRC_DIR/$f" ]]; then
    echo "ERROR: $SRC_DIR/$f missing — run from inside the cloned repo." >&2
    exit 1
  fi
done

# ---------- file-copy helper ----------
# Try plain cp first. If that fails (macOS App Management protection), fall
# back to Finder via osascript which still has write permission on /Applications.
write_to_app() {
  local src="$1" dst_basename
  dst_basename="$(basename "$src")"
  if cp "$src" "$APP_DIR/$dst_basename" 2>/dev/null; then
    return 0
  fi
  echo "    (direct cp blocked by macOS App Management, falling back to Finder)"
  osascript <<APPLE >/dev/null
  tell application "Finder"
    duplicate POSIX file "$src" to POSIX file "$APP_DIR/" with replacing
  end tell
APPLE
}

# ---------- 1. backup index html files ----------
echo "==> Backing up index html files (only if no .bak exists)"
STAGE="$(mktemp -d -t evernote-mermaid-patch)"
trap 'rm -rf "$STAGE"' EXIT

for f in index.html index_darkmode.html; do
  if [[ -f "$APP_DIR/$f.bak" ]]; then
    echo "    $f.bak already exists, skipping backup"
  else
    cp "$APP_DIR/$f" "$STAGE/$f.bak"
    write_to_app "$STAGE/$f.bak"
    echo "    backed up $f -> $f.bak"
  fi
done

# ---------- 2. install mermaid.min.js + mermaid-patch.js ----------
echo "==> Installing mermaid.min.js (v11) and mermaid-patch.js"
write_to_app "$SRC_DIR/mermaid.min.js"
write_to_app "$SRC_DIR/mermaid-patch.js"

# ---------- 3. patch index html files ----------
echo "==> Patching index.html and index_darkmode.html"
patch_html() {
  local target="$1" tmpfile="$STAGE/$(basename "$1")"
  cp "$APP_DIR/$target" "$tmpfile"
  if grep -q 'mermaid-patch.js' "$tmpfile"; then
    echo "    $target already patched, skipping"
    return
  fi
  /usr/bin/sed -i '' \
    -e 's#<script type="text/javascript" src="main.min.js"></script>#<script type="text/javascript" src="./mermaid.min.js"></script>\
  <script type="text/javascript" src="main.min.js"></script>\
  <script type="text/javascript" src="./mermaid-patch.js"></script>#' \
    "$tmpfile"
  if ! grep -q 'mermaid-patch.js' "$tmpfile"; then
    echo "    ERROR: failed to inject <script> tags into $target" >&2
    return 1
  fi
  write_to_app "$tmpfile"
  echo "    patched $target"
}
patch_html "index.html"
patch_html "index_darkmode.html"

# ---------- done ----------
echo
echo "Done."
echo "  1. Fully quit 印象笔记 (⌘Q + verify in Activity Monitor)."
echo "  2. Relaunch 印象笔记."
echo "  3. Open any markdown note — bottom-right should show a green badge:"
echo "       mermaid v11.x (N cbm)"
echo
echo "Rollback: ./uninstall.sh   (or ./uninstall.sh --purge to also delete .bak files)"
