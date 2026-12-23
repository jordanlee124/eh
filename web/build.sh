#!/bin/sh
# Makes the browser version in out/. Needs Godot 4.8 and its web export templates.
set -e
cd "$(dirname "$0")/.."
rm -rf out && mkdir out && touch out/.gdignore
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release Web out/index.html
# Some hosts won't serve a .pck file, so the game's own files travel inside a script.
printf 'window.GAME_PACK="%s";\n' "$(base64 -w0 out/index.pck)" > out/pack.js
rm -f out/index.pck out/index.png out/index.apple-touch-icon.png
