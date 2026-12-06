#!/bin/sh
# Fetches the raw data the maps are built from (DATA.md) into data/raw/ (not committed):
#   sh tools/fetch_data.sh
# The Copernicus DEM GLO-30 tile N44 E011, cropped with GDAL (in Docker) straight from the public
# AWS bucket; OpenStreetMap from the Overpass API (retried with backoff when it is busy).
set -e
cd "$(dirname "$0")/.."
mkdir -p data/raw
cd data/raw
TILE=Copernicus_DSM_COG_10_N44_00_E011_00_DEM
docker run --rm -v "$PWD":/d -w /d ghcr.io/osgeo/gdal:alpine-small-latest \
  gdal_translate -q -projwin 11.02 44.54 11.38 44.39 -of ENVI \
  "/vsicurl/https://copernicus-dem-30m.s3.amazonaws.com/$TILE/$TILE.tif" dem.bil
overpass() {
  out=$1 q=$2 w=30
  for i in 1 2 3 4 5 6; do
    for u in https://overpass-api.de/api/interpreter https://overpass.private.coffee/api/interpreter; do
      curl -s --max-time 280 -A 'zappolino-map-builder' "$u" --data-urlencode "data=$q" > "$out.tmp" || true
      if head -c 20 "$out.tmp" | grep -q '{'; then mv "$out.tmp" "$out"; echo "$out from $u"; return 0; fi
    done
    sleep $w; w=$((w * 2))
  done
  echo "Overpass did not answer for $out" >&2
  return 1
}
overpass osm-lines.json '[out:json][timeout:250];(way["waterway"~"river|stream"](44.39,11.02,44.53,11.38);way["highway"~"^(primary|secondary|tertiary|unclassified)$"](44.39,11.02,44.53,11.38);way["historic"="city_walls"](44.48,11.30,44.52,11.37);way["barrier"="city_wall"](44.48,11.30,44.52,11.37);way["highway"]["name"~"^Viale "](44.48,11.30,44.52,11.37);way["landuse"~"forest|vineyard|orchard"](44.41,11.06,44.48,11.16);way["natural"="wood"](44.41,11.06,44.48,11.16););out geom tags;'
overpass osm-places.json '[out:json][timeout:90];(node["place"](44.40,11.03,44.53,11.37);node["historic"](44.40,11.03,44.53,11.37);way["historic"~"castle|city_gate|city_walls|tower"](44.40,11.03,44.53,11.37);node["name"~"Porta San Felice|Zappolino|Monteveglio"];);out center tags;'
