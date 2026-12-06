#!/bin/sh
# Copies what the buildings use from Quaternius's Medieval Village MegaKit (Standard, CC0 1.0) into
# assets/village/: six of its tiling textures, shrunk to 512 px (the round tiles without their
# green moss), and the few small models used (an arched door, shutters, a chimney, a fence, a
# cart), their glTF rewritten without the textures and normal maps the game does not load
# (src/game/arch.gd gives them its own materials). The rest of the pack is not copied. Godot's
# .import files are kept (the textures import as lossy WebP with mipmaps, see the README).
#   sh tools/village.sh [/path/to/assets]      (default /srv/games/assets)
# Needs ImageMagick (convert) and Python 3.
set -e
cd "$(dirname "$0")/.."
SRC=${1:-/srv/games/assets}
KIT="$SRC/Medieval Village MegaKit[Standard]/Medieval Village MegaKit[Standard]"
OUT=assets/village
[ -d "$KIT/glTF" ] || { echo "no MegaKit at $KIT" >&2; exit 1; }

# textures: the game's name = the pack's base colour
TEX="plaster=T_Plaster_BaseColor brick=T_RedBrick_BaseColor stone=T_UnevenBrick_BaseColor tiles=T_RoundTiles_BaseColor trim=T_RockTrim_BaseColor wood=T_WoodTrim_BaseColor"
MODELS="Door_1_Round WindowShutters_Thin_Flat_Closed WindowShutters_Thin_Flat_Open Prop_Chimney2 Prop_WoodenFence_Single Prop_Wagon"

mkdir -p "$OUT/textures" "$OUT/models"
find "$OUT" -type f ! -name '*.import' -delete
tmp=$(mktemp -d)
for e in $TEX; do
  name=${e%%=*} src="$KIT/Textures/${e#*=}.png"
  convert "$src" -resize 512x512 -strip "$tmp/$name.png"
  if [ "$name" = tiles ]; then
    # The moss: where green beats red, the tile's own terracotta, shaded as the pixel was.
    convert "$tmp/$name.png" -fx "g>r*0.92?1:0" -colorspace gray -morphology dilate disk:1.5 -blur 0x0.8 "$tmp/mask.png"
    convert "$tmp/$name.png" -colorspace gray -fill "#b6502e" -tint 100 "$tmp/flat.png"
    convert "$tmp/$name.png" "$tmp/flat.png" "$tmp/mask.png" -composite "$tmp/$name.png"
  fi
  cp "$tmp/$name.png" "$OUT/textures/$name.png"
done
rm -rf "$tmp"
for m in $MODELS; do
  python3 -I - "$KIT/glTF/$m.gltf" "$OUT/models/$m.gltf" <<'EOF'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
j = json.load(open(src))
for m in j.get('materials', []):
    for k in ('normalTexture', 'occlusionTexture', 'emissiveTexture'):
        m.pop(k, None)
    pbr = m.get('pbrMetallicRoughness', {})
    pbr.pop('baseColorTexture', None)
    pbr.pop('metallicRoughnessTexture', None)
for k in ('textures', 'images', 'samplers'):
    j.pop(k, None)
json.dump(j, open(dst, 'w'), separators=(',', ':'))
EOF
  cp "$KIT/glTF/$m.bin" "$OUT/models/$m.bin"
done
cp "$KIT/License_Standard.txt" "$OUT/License.txt"
# import files of models no longer copied
for f in "$OUT"/*/*.import; do [ -e "${f%.import}" ] || rm -f "$f"; done
echo "$OUT: $(find "$OUT" -type f | wc -l | tr -d ' ') files, $(du -sh "$OUT" | cut -f1)"
