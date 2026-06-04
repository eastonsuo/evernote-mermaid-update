#!/usr/bin/env bash
# Install the [toc] link fix for 印象笔记 Mac client.
#
# The bundled markdown renderer generates TOC entries with
#     <a href="javascript:document.getElementById('...').scrollIntoView();">
# which WKWebView hands to NSWorkspace as an unknown URL, popping the
# "No app set to open this URL" dialog. toc-patch.js intercepts the click
# in capture phase, decodes the (multi-percent-encoded) id, and scrolls
# the target into view.
#
# Re-run after every 印象笔记 update (each update overwrites the bundle).

set -euo pipefail

APP_DIR="/Applications/印象笔记.app/Contents/Resources/common-markdown-mac"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ ! -d "$APP_DIR" ]]; then
  echo "ERROR: $APP_DIR not found." >&2
  exit 1
fi

if [[ ! -f "$SRC_DIR/toc-patch.js" ]]; then
  echo "ERROR: $SRC_DIR/toc-patch.js missing — run from inside the cloned repo." >&2
  exit 1
fi

write_to_app() {
  local src="$1" dst_basename
  dst_basename="$(basename "$src")"
  if cp "$src" "$APP_DIR/$dst_basename" 2>/dev/null; then return 0; fi
  echo "    (direct cp blocked by macOS App Management, falling back to Finder)"
  osascript <<APPLE >/dev/null
  tell application "Finder"
    duplicate POSIX file "$src" to POSIX file "$APP_DIR/" with replacing
  end tell
APPLE
}

STAGE="$(mktemp -d -t evernote-toc-install)"
trap 'rm -rf "$STAGE"' EXIT

echo "==> Backing up index html files (only if no .bak exists)"
for f in index.html index_darkmode.html; do
  if [[ -f "$APP_DIR/$f.bak" ]]; then
    echo "    $f.bak already exists, skipping backup"
  else
    cp "$APP_DIR/$f" "$STAGE/$f.bak"
    write_to_app "$STAGE/$f.bak"
    echo "    backed up $f -> $f.bak"
  fi
done

echo "==> Installing toc-patch.js"
write_to_app "$SRC_DIR/toc-patch.js"

echo "==> Injecting <script> tag into index.html / index_darkmode.html"
patch_html() {
  local target="$1" tmpfile="$STAGE/$(basename "$1")"
  cp "$APP_DIR/$target" "$tmpfile"
  if grep -q 'toc-patch.js' "$tmpfile"; then
    echo "    $target already has toc-patch script, skipping"
    return
  fi
  # Prefer placement right after mermaid-patch.js if present, otherwise after
  # main.min.js. This patch is independent of mermaid-core-update.
  if grep -q 'mermaid-patch.js' "$tmpfile"; then
    /usr/bin/sed -i '' \
      -e 's#<script type="text/javascript" src="./mermaid-patch.js"></script>#&\
  <script type="text/javascript" src="./toc-patch.js"></script>#' \
      "$tmpfile"
  else
    /usr/bin/sed -i '' \
      -e 's#<script type="text/javascript" src="main.min.js"></script>#&\
  <script type="text/javascript" src="./toc-patch.js"></script>#' \
      "$tmpfile"
  fi
  if ! grep -q 'toc-patch.js' "$tmpfile"; then
    echo "    ERROR: failed to inject toc-patch <script> into $target" >&2
    return 1
  fi
  write_to_app "$tmpfile"
  echo "    patched $target"
}
patch_html "index.html"
patch_html "index_darkmode.html"

echo
echo "Done."
echo "  1. Fully quit 印象笔记 (⌘Q + verify in Activity Monitor)."
echo "  2. Relaunch 印象笔记."
echo "  3. Click any heading in a [toc] block — should now scroll to that"
echo "     heading instead of popping the 'No app to open URL' dialog."
echo
echo "Rollback: ./uninstall.sh   (or ./uninstall.sh --purge to also delete .bak files)"
