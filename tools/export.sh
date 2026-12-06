#!/bin/sh
# Exports Zappolino 1325 for the web (Godot 4.4.1, single-threaded: no cross-origin isolation
# needed) and assembles a build folder (for the site, Wavedash and itch.io alike):
#   sh tools/export.sh <folder>      default build/web
# The Godot files (index.html from web/shell.html, index.js, index.wasm, index.pck, the audio
# worklets) plus the page's own: the manifest and icons, the achievements (their list, the
# Italian words, the openachievements library) and the Wavedash hook. The service worker is not
# copied: the site adds it (Pages workflow); the platforms do without.
# GODOT: a godot binary to use instead of tools/godot.sh's Docker image (CI sets it).
set -e
cd "$(dirname "$0")/.."
out=${1:-build/web}
mkdir -p "$out"
rm -rf "$out"/*
if [ -n "${GODOT:-}" ]; then
  "$GODOT" --headless --import >/dev/null 2>&1 || true
  "$GODOT" --headless --export-release "Web" "$out/index.html"
else
  sh tools/godot.sh --headless --import >/dev/null 2>&1 || true
  sh tools/godot.sh --headless --export-release "Web" "$out/index.html"
fi
[ -f "$out/index.pck" ] || { echo "export failed: no $out/index.pck" >&2; exit 1; }
# Godot's own icon files are not used (the page has its own).
rm -f "$out/index.icon.png" "$out/index.apple-touch-icon.png" "$out/index.png"
mkdir -p "$out/vendor/openachievements" "$out/icons"
cp web/manifest.webmanifest web/achievements.json web/achievements-text.js web/wavedash.js "$out/"
cp web/vendor/openachievements/openachievements.js web/vendor/openachievements/openachievements.wasm \
   web/vendor/openachievements/LICENSE-MIT.txt web/vendor/openachievements/VERSION "$out/vendor/openachievements/"
cp web/icons/*.png "$out/icons/"
echo "$out: $(find "$out" -type f | wc -l | tr -d ' ') files, $(du -sh "$out" | cut -f1)"
