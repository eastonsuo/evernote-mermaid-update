#!/usr/bin/env bash
# Revert the mermaid v11 patch and restore the bundled mermaid 8.14.0.
#
# Usage:
#   ./uninstall.sh           # restore index.html from .bak, remove mermaid files, KEEP .bak
#   ./uninstall.sh --purge   # also delete .bak files (use only after all patches are uninstalled)

set -euo pipefail

APP_DIR="/Applications/印象笔记.app/Contents/Resources/common-markdown-mac"
PURGE=0
[[ "${1:-}" == "--purge" ]] && PURGE=1

if [[ ! -d "$APP_DIR" ]]; then
  echo "ERROR: $APP_DIR not found." >&2
  exit 1
fi

delete_from_app() {
  local f="$APP_DIR/$1"
  [[ -e "$f" ]] || return 0
  if rm -f "$f" 2>/dev/null; then
    echo "    removed $1"; return 0
  fi
  osascript <<APPLE >/dev/null 2>&1 || true
  tell application "Finder"
    delete POSIX file "$f"
  end tell
APPLE
  [[ ! -e "$f" ]] && echo "    removed $1 (via Finder)" || echo "    WARN: could not remove $1" >&2
}

write_to_app() {
  local src="$1" dst_basename
  dst_basename="$(basename "$src")"
  if cp "$src" "$APP_DIR/$dst_basename" 2>/dev/null; then return 0; fi
  osascript <<APPLE >/dev/null
  tell application "Finder"
    duplicate POSIX file "$src" to POSIX file "$APP_DIR/" with replacing
  end tell
APPLE
}

STAGE="$(mktemp -d -t evernote-mermaid-uninstall)"
trap 'rm -rf "$STAGE"' EXIT

echo "==> Stripping mermaid <script> tags from index.html / index_darkmode.html"
for f in index.html index_darkmode.html; do
  if [[ ! -f "$APP_DIR/$f" ]]; then
    echo "    WARN: $f missing" >&2; continue
  fi
  cp "$APP_DIR/$f" "$STAGE/$f"
  /usr/bin/sed -i '' \
    -e '/<script[^>]*src="\.\/mermaid\.min\.js"[^>]*><\/script>/d' \
    -e '/<script[^>]*src="\.\/mermaid-patch\.js"[^>]*><\/script>/d' \
    "$STAGE/$f"
  write_to_app "$STAGE/$f"
  echo "    cleaned $f"
done

echo "==> Removing mermaid files"
delete_from_app mermaid.min.js
delete_from_app mermaid-patch.js

if [[ $PURGE -eq 1 ]]; then
  echo "==> --purge: removing index .bak files"
  delete_from_app index.html.bak
  delete_from_app index_darkmode.html.bak
fi

echo
echo "Done. Restart 印象笔记 to drop the cached patched bundle."
