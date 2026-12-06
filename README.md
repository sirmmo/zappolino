# Zappolino 1325

*Vorrei cantar quel memorando sdegno / ch’infiammò giá ne’ fieri petti umani / un’infelice e vil
Secchia di legno, / che tolsero ai Petroni i Gemignani.* (Tassoni, *La secchia rapita*, I, 1)

A capture-the-flag game where the flag is a wooden bucket. On 15 November 1325, at Zappolino in
the hills between Bologna and Modena, the Ghibellines of Modena under Passerino Bonacolsi routed
the larger Guelph army of Bologna, chased it to the city's gates and, as tradition has it, carried
off a bucket from a well by Porta San Felice. The bucket is still in Modena; Alessandro Tassoni
made a mock-epic of it. Here there is **one bucket, fought over**: whoever grabs it must carry it
home while everyone hunts the carrier. Comic and heroic, never gory: the fallen tumble over, see
stars and come back.

Play: https://ingmmo.com/zappolino/ · Italian by default, English selectable. Desktop (keys and
mouse, third person) and phone (a touch stick and buttons, with aim assist). Solo against the
computer, or online in a room with friends. Built with [Godot](https://godotengine.org) 4.4.

## The modes (each can be chosen; all rules are toggles)

* **La Secchia** (the main mode). One bucket at a well half-way between the camps, on the field of
  Zappolino: take it and carry it to your own camp. First to three buckets (or the most when time
  runs out). The well is mid-field rather than at Bologna's (as in history) because that plays
  best: neither side is nearer, the fight gathers in the middle, and the carry home is a gauntlet
  both ways.
* **Zappolino 1325** (the historical scenario). Modena, outnumbered, attacks from the Ziribega
  plateau; Bologna holds the slope below its castle. The bucket is at Bologna's well: Modena must
  take it and bring it back to its camp; Bologna wins by holding the field until time runs out.
* **La corsa alla secchia** (the chase). The road across the plain to Bologna: the walls (a
  palisade in 1325) and three gates, Porta San Felice in the middle. The bucket is at a well in
  front of the gate; the pursuers camp past the Reno and must carry it back across the Lavino, the
  road home to Modena, while the city pours out of its gates. Here the sides are even: Bologna's
  army had just been routed.

## The bucket's rules

* **Pickup:** walk onto it. Online it is a claim the server arbitrates: first to ask gets it.
* **Carrying** slows you (three quarters of your speed) and you cannot use your weapon; you can
  **pass** it (Q: to the ally most in front, or ten metres ahead: it flies, lands, and anyone can
  take it) or **put it down** (F).
* **A dropped bucket** (put down, or fallen with its carrier) returns to its well after 20 s if
  nobody takes it (12 s in the chase). In *Zappolino 1325* a Bolognese who touches it takes it
  straight home (a toggle; off by default in the chase).
* **Scoring:** carry it into your goal (your camp; in the scenarios only Modena scores).
* **Mounted knights** cannot pick it up (you need to get down to lift a bucket); a rule lets them
  carry it, at half speed.

## The fighters

| | | |
|---|---|---|
| **Cavaliere** (knight) | 150 hp, 10.5 m/s, turns slowly | the lance: a charge at full gallop hits up to two, hard; cannot take the bucket |
| **Balestriere** (crossbowman) | 80 hp | bolts to 42 m, 55 damage, 2.4 s to reload; hills stop bolts |
| **Pavesaro** (pavise-bearer) | 130 hp, slow | the big painted pavise, planted (right button), stops bolts from the front and three quarters of a blow |
| **Fante** (spearman) | 100 hp | long reach, double damage against horses |
| **Alfiere** (banner-bearer) | 100 hp | allies near the standard move 10 % faster and take 20 % less; the rally (R) restores 30 to all near |

Readable at a glance: every fighter wears the commune's livery (Bologna, a red cross on white;
Modena, a blue cross on gold) and its class's helmet and arms. Choose with 1–5 (after a fall,
for the next life).

**Controls.** Desktop: WASD to move, the mouse to look (click to capture it), left button to
strike or shoot, right button to plant the pavise, Shift to sprint, Q to pass, F to put the
bucket down, R to rally, Tab for the scores, Esc to pause. Phone: a stick under the left thumb,
drag the right half to look, buttons for strike, block, run, pass, drop and rally (only those
that do something now); the strike turns to the best target in front.

## Rules, toggles and presets

Every gameplay feature is its own toggle (or number), in five groups, and the presets set them
together. Online, the host's rules go in the room's settings: everyone sees them in the lobby and
plays by them.

* **Match:** fighters per side (1–8), computer fighters in the empty places, their skill, length
  (minutes, or none), buckets to win, historic numbers (one more Bolognese at Zappolino),
  attacker waves (in the scenarios Modena comes back in half the time).
* **The bucket:** slows its carrier; the carrier is unarmed; passing; dropping; returns to the
  well (and after how long); knights may carry it; the carrier is marked on the map; in the
  scenarios, Bologna's touch takes a dropped bucket home.
* **Fighters:** each of the five classes on or off.
* **Combat:** the fallen come back (and after how long); friendly fire; pavises block; standards
  and the rally; spears against horses; the knights' charge; blows push back; sprinting.
* **The land:** climbs slow you; rivers slow you; hills stop bolts.

Each mode proposes a few values when chosen (buckets to win: 3, 1, 1; the chase: no touch-return,
a 12 s return); the host may change them. Presets: **Classica** (the defaults), **Arcade** (quick returns, knights carry, flat-footed land,
five buckets), **Storica** (friendly fire, no carrier marker, slower returns), **Mischia** (no
knights or crossbows), **Caos** (everything loose: friendly fire, carriers armed and fast, two-second
returns).

## Online

Rooms on Lilienstern's realtime server (`wss://lilienstern.fantasymaps.org/rt`, protocol in
[sirmmo/lilienstern](https://github.com/sirmmo/lilienstern)'s `docs/REALTIME.md`): open one, share
the code or the link (`?room=CODE`), pick a side and a fighter; the host picks the mode and the
rules and starts; computer fighters fill the places. Positions go on the state channel; the
bucket's pickup is a claim; hits, falls, drops, returns, goals and the end are ordered events
refereed by the host. Who decides what, and the honest trade-offs in latency and cheating:
[docs/NETWORK.md](docs/NETWORK.md). No new server: the game speaks the same JSON as the
browser library, from GDScript (`src/net/realtime.gd`).

## History

The in-game *Storia* page and [docs/HISTORY.md](docs/HISTORY.md) (the research, sourced line by
line, with the disagreements: the date, the numbers, where the bucket was taken, the heraldry, the
walls in 1325). Sources: Wikipedia (Italian and English), Treccani (Dizionario Biografico,
Enciclopedia Italiana), the Comune di Modena and the Comune di Bologna, and Tassoni's text on
Wikisource. The lines of the poem in the game are copied from Wikisource with canto and stanza.

The *Riferimento storico* (Historical note), from the title and the pause menu, in Italian and
English: why *La secchia rapita* is not history (it fuses the war of 1249, Fossalta and King
Enzo, with that of 1325), the real battle, and the older frontier between Lombard Modena and
Bologna in the Byzantine Exarchate of Ravenna (the *Romania* that named Romagna), on a small map;
then why a straight line from that frontier to the Guelph and Ghibelline wars is a reading, not a
proof. Twenty-eight numbered sources with links, and where they disagree, in
[docs/REFERENCE.md](docs/REFERENCE.md) (`src/game/reference.gd` has the same text).

## The buildings

Built in code (`src/game/arch.gd`, `src/game/forts.gd`) from Quaternius's *Medieval Village
MegaKit* (CC0): its tiling textures (plaster, brick, field stone, the round *coppi* tiles, a stone
trim and a wood trim) on walls and roofs shaped to each building's footprint, and a few of its
small models (an arched door, shutters, a chimney, a fence, a cart). In the country, farmhouses
in plaster, brick or field stone with brick plinths, stone quoins and outside stairs, barns over a
portico of round arches with the hayloft above, tower-houses and dovecotes, a chapel with a bell
gable in each village, haystacks round their poles; in Bologna, porticoed houses and the towers;
low-pitched tiled roofs everywhere. Zappolino's castle is a keep on a battered base with corner
bartizans and a hoarding, drawn on its obstacle alone (it stands in the field); Oliveto and
Monteveglio, beyond the field, have their walls, towers and gates, and Monteveglio its abbey
church and bell tower. Bologna's palisade of 1325 has sharpened stakes, rails and watch-towers;
the gates are brick gate-towers, Porta San Felice with an upper storey under a roof. The wells
have a brick curb, a stone coping and a windlass under a little roof.

Every house sits on its obstacle's footprint (`world.gd`'s boxes): in the field nothing stands out
of it at a fighter's height, so what you see is what stops you; beyond the field the houses get
their stairs, deeper porticoes and yards. The houses are merged a 64 m chunk at a time into one
mesh per material (seven at most), and drawn as plain coloured shapes beyond 95–260 m (by the
quality setting). `tools/village.sh` copies the textures (shrunk to 512 px, imported as lossy
WebP with mipmaps) and models used, and nothing else, from the pack.

## Achievements

Kept in the browser and reported where the game runs (Wavedash) by
[openachievements](https://github.com/sirmmo/openachievements) (vendored in
`web/vendor/openachievements`), called from Godot through `JavaScriptBridge`; Italian titles come
from the page's `localize`.

`LA_SECCHIA_E_NOSTRA` (La secchia è nostra!), `PASSERINO`, `MOCK_EPIC` (Eroicomico),
`PORTA_SAN_FELICE`, `PRATI_DI_SALETTO`, `ELENA` (Elena in una secchia), `CAPPONE` (Era un cappone),
`PAVESE`, `BALESTRA`, `GONFALONE`, `PALIO`, `IN_COMPAGNIA`. Stats: `matches`, `buckets`,
`knockdowns`. The list is `src/game/achievements.gd`; `tools/make_achievements.py` writes
`web/achievements.json` and the Italian words from it.

## Building, testing

Godot 4.4.1 (the `barichello/godot-ci:4.4.1` Docker image has it with the export templates;
`tools/godot.sh` runs it):

```sh
sh tools/godot.sh --headless --import
sh tools/godot.sh --headless -s tests/run_tests.gd            # the rules: bucket, classes, toggles, modes
sh tools/godot.sh --headless -s tests/sim_bots.gd -- 10       # bot against bot, every mode
GODOT_DOCKER_ARGS="--network host" sh tools/godot.sh --headless -s tests/net_match.gd -- ws://127.0.0.1:8099/rt
sh tools/export.sh build/web                                  # the web build (+ the page's files)
```

`tests/net_match.gd` needs a lilienstern-server (`LIL_ADDR=127.0.0.1:8099 LIL_DATA= cargo run -p
lilienstern-server` in that repository). URL parameters help testing: `?play=secchia&team=modena&cls=fante`
starts a match, `?lang=en`, `?detail=0..2`, `?shadows=0`, `?rt=ws://…` another server,
`?showcase=1` the fighters lined up, `?reference=0..4` the historical note's pages,
`?attract=corsa&noui=1&look=x,z,yaw,pitch,dist[,up]` a fixed view of any place (for screenshots);
`window.__zap` holds the state.

**The web export** is single-threaded (`variant/thread_support=false`, Godot ≥ 4.3), so it needs no
cross-origin isolation (COOP/COEP) headers, which GitHub Pages cannot send: plain files work on
Pages, itch.io and Wavedash. The page is `web/shell.html` (Godot's custom HTML shell).

**Deploying:** `.github/workflows/pages.yml` tests, exports and deploys to GitHub Pages
(https://ingmmo.com/zappolino/), adding `web/sw.js` stamped with the commit (installable, playable
offline solo; only caches named `zappolino-*` are ever deleted). `wavedash.yml` and `itch.yml`, by
hand, upload the same build without the service worker (`tools/wavedash.sh`, `tools/itch.sh`;
`wavedash.toml` with an empty `game_id` until the project exists).

## Credits and licences

* **Code:** GPL-3.0-or-later (LICENSE). By Marco Montanari.
* **Engine:** Godot 4.4.1, MIT (https://godotengine.org/license).
* **Models:** Kenney, CC0 1.0 (www.kenney.nl): the trees of the *Nature Kit* and the horse of the
  *Prototype Kit* (their licence files are in `assets/models/*/License.txt`). Quaternius,
  *Medieval Village MegaKit* (Standard, free version), CC0 1.0 (quaternius.com): six textures and
  six small models used by the buildings (`assets/village/`, its licence in
  `assets/village/License.txt`; copied by `tools/village.sh`). Made in code: the fighters, the
  bucket, pavises, standards, weapons, the shapes of the buildings, the terrain.
* **Fonts:** IM Fell English (Igino Marini) and Alegreya (Huerta Tipográfica), SIL Open Font
  License 1.1 (`assets/fonts/OFL-*.txt`).
* **Sounds and music:** original, synthesised by `tools/make_sounds.py`; no samples or recordings.
* **Map data:** © OpenStreetMap contributors, ODbL 1.0; the maps' JSON files are a derived database
  under the ODbL. Terrain: Copernicus DEM GLO-30, © DLR e.V. 2010-2014 and © Airbus Defence and
  Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved
  (free use and redistribution with this attribution). See [DATA.md](DATA.md).
* **Text:** Alessandro Tassoni, *La secchia rapita* (1622–1630), public domain, from Wikisource
  (ed. G. Rossi, Laterza, 1930). English glosses are ours.
* **Online:** Lilienstern's realtime rooms (GPL-3.0-or-later); the protocol client is a port of its
  `web/realtime/realtime.js`. **Achievements:** openachievements (MIT). **Wavedash hook:** from the
  author's Dirigente Movimento (GPL-3.0-or-later).
* Asset packs considered and not used: the Kenney *Mini Characters* (they read as modern people),
  the Kenney *Castle Kit* and *Fantasy Town Kit* and the KayKit *Medieval Builder Pack* (CC0, but
  fantasy-flavoured and untextured next to the MegaKit's brick and tiles), Quaternius's other packs
  (the *Ultimate Textured Building Pack* is modern), the bought Humble packs (none needed).
