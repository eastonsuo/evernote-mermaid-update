#!/usr/bin/env bash
# Revert the mermaid v11 patch and restore the bundled mermaid 8.14.0.
#
# Usage:
#   ./uninstall.sh           # restore index.html from .bak, remove injected files, KEEP .bak
#   ./uninstall.sh --purge   # also delete .bak files

set -euo pipefail

APP_DIR="/Applications/印象笔记.app/Contents/Resources/common-markdown-mac"
PURGE=0
[[ "${1:-}" == "--purge" ]] && PURGE=1

if [[ ! -d "$APP_DIR" ]]; then
  echo "ERROR: $APP_DIR not found." >&2
  exit 1
fi

# Try direct rm first, fall back to Finder if macOS App Management blocks it.
delete_from_app() {
  local f="$APP_DIR/$1"
  [[ -e "$f" ]] || return 0
  if rm -f "$f" 2>/dev/null; then
    echo "    removed $1"
    return 0
  fi
  osascript <<APPLE >/dev/null 2>&1 || true
  tell application "Finder"
    delete POSIX file "$f"
  end tell
APPLE
  if [[ ! -e "$f" ]]; then
    echo "    removed $1 (via Finder)"
  else
    echo "    WARN: could not remove $1" >&2
  fi
}

write_to_app() {
  local src="$1" dst_basename
  dst_basename="$(basename "$src")"
  if cp "$src" "$APP_DIR/$dst_basename" 2>/dev/null; then
    return 0
  fi
  osascript <<APPLE >/dev/null
  tell application "Finder"
    duplicate POSIX file "$src" to POSIX file "$APP_DIR/" with replacing
  end tell
APPLE
}

STAGE="$(mktemp -d -t evernote-mermaid-uninstall)"
trap 'rm -rf "$STAGE"' EXIT

echo "==> Restoring index.html / index_darkmode.html from .bak"
for f in index.html index_darkmode.html; do
  if [[ -f "$APP_DIR/$f.bak" ]]; then
    cp "$APP_DIR/$f.bak" "$STAGE/$f"
    write_to_app "$STAGE/$f"
    echo "    restored $f"
  else
    echo "    WARN: $f.bak missing, leaving $f as-is" >&2
  fi
done

echo "==> Removing injected files"
delete_from_app mermaid.min.js
delete_from_app mermaid-patch.js

if [[ $PURGE -eq 1 ]]; then
  echo "==> --purge: removing .bak files"
  delete_from_app index.html.bak
  delete_from_app index_darkmode.html.bak
fi

echo
echo "Done. Fully quit and restart 印象笔记 to drop the cached patched bundle."
