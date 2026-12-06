# Data: the maps and their sources

Zappolino 1325's two maps are built from open data by `tools/build_maps.py` (Python 3, standard
library only) into `maps/campo.json` + `maps/campo.bin` and `maps/strada.json` + `maps/strada.bin`.
The raw downloads live in `data/raw/` (not committed); `tools/fetch_data.sh` fetches them again.

## Terrain: Copernicus DEM GLO-30

* **What:** the Copernicus Digital Elevation Model, global, 30 m (1 arc-second), tile
  `Copernicus_DSM_COG_10_N44_00_E011_00_DEM`, read from the public AWS bucket
  `copernicus-dem-30m` and cropped with GDAL to 11.02–11.38 E, 44.39–44.54 N.
* **Licence:** free of charge, worldwide, for any use including commercial, with redistribution of
  the data and derived products allowed, provided this attribution is kept:
  *© DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by
  the European Union and ESA; all rights reserved.* (Licence for the Copernicus DEM GLO-30 and
  GLO-90, ESA/Copernicus.) The game ships only a derived product: heights resampled to a 2.5 m and
  2 m game grid (a few tens of kilobytes), not the DEM.
* **How it is used:** each map's grid point is turned back into latitude and longitude and the DEM
  is sampled there (bilinear); heights are divided by the vertical scale (7.5 for the field, 10
  for the road), quantised to 2 cm and stored as 16-bit integers, the top bit marking water.
  River beds are carved half a metre.

## Everything else: OpenStreetMap

* **What:** roads (primary to unclassified on the field, primary and secondary on the road),
  rivers and streams, woods and forests, vineyards and orchards, places (towns, villages,
  hamlets, farms), castles, Bologna's ring roads and gates (Porta San Felice, Porta Lame, Porta
  Saragozza), fetched from the Overpass API in December 2026.
* **Licence:** © OpenStreetMap contributors, Open Database License 1.0
  (https://www.openstreetmap.org/copyright). The maps' JSON files are a derived database
  (simplified and projected geometry) and are themselves under the ODbL; the game credits
  OpenStreetMap on its credits page and in every map file (`sources`).
* **How it is used:** projected to game metres around each map's centre (equirectangular),
  simplified (Douglas–Peucker, 0.5–0.6 m), clipped to the map. Villages become a few houses
  each (more for towns, one for a farm), placed by a seeded random generator off the roads and
  rivers; woods are filled with oaks (and some cypresses); vineyards become rows of vines.

## The two maps

| | Field of Zappolino (`campo`) | The road to Bologna (`strada`) |
|---|---|---|
| Centre | 44.4410 N, 11.0935 E | between 44.4920 N, 11.1250 E (below Crespellano) and Porta San Felice |
| Scale | 1:15 across, heights 1:7.5 (twice as steep) | about 1:66 along the road, 1:36 across, heights 1:10 |
| Playable | 250 × 190 m (game) | 280 × 120 m |
| Drawn | 480 × 450 m (Monteveglio and Oliveto as scenery) | 360 × 200 m |
| Modes | La Secchia, Zappolino 1325 | La corsa alla secchia |
| Places | the Ziribega (Modena's camp), the Prati di Saletto below the castle (Bologna's), the Bersagliera, Zappolino, Fagnano, Monteveglio, Oliveto; the Samoggia to the east | Crespellano, Zola Predosa, Casalecchio, the Lavino and the Reno, Porta San Felice, Lame and Saragozza, the Asinelli and Garisenda towers beyond |

The camps, wells and goals are named points in each file (`points`, `goals`, `spawns`, and
`modes` for what changes per mode). The road map's walls are line segments with gaps at the
gates and a small waypoint graph through them for the computer's fighters.

## Rebuilding

```sh
sh tools/fetch_data.sh                 # GDAL (Docker) for the DEM, curl for Overpass
python3 tools/build_maps.py            # maps/*.json, maps/*.bin
python3 tools/build_maps.py --preview  # also build/preview-*.png (needs Pillow)
```

The builder is deterministic (seeded); re-running it on the same downloads gives the same files.

## Not data, but recorded here too: the buildings' assets

The buildings (src/game/arch.gd, forts.gd) use six textures and six small models from Quaternius's
*Medieval Village MegaKit* (Standard, the free version), **CC0 1.0 Universal** per the pack's
`License_Standard.txt` (copied to `assets/village/License.txt`): plaster, red brick, uneven
(field) stone, round tiles (with the moss painted out), the rock trim and the wood trim, shrunk to
512 px; an arched door, closed and open shutters, a chimney, a wooden fence and a cart, their glTF
stripped of texture references. `tools/village.sh` copies them from the unpacked pack; nothing else
of it is in the repository. The houses are placed where the map's houses are (OpenStreetMap
villages, above), on their footprints.

