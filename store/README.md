# Store art and text

What Zappolino 1325's store pages use, on Wavedash and on itch.io. None of it is part of the
game's builds (`tools/export.sh` copies only the game's own files). Made by
`tools/store/capture.mjs` (Playwright against a local server of the web build, WebGL through
SwiftShader, so the matches run with big simulation steps) and `tools/store/compose.mjs` (the
frames with the game's own fonts, IM Fell English and Alegreya).

| File | Size | What it shows |
|---|---|---|
| `cover.png` | 1920 × 1080 | The logo over a fight at Bologna's well below Zappolino. |
| `itch-cover.png` | 630 × 500 | The logo over the fighters of both communes. |
| `itch-banner.png` | 1920 × 600 (`itch-banner-960.png` 960 × 300) | The logo over the fight. |
| `screenshot-1-title.png` | 1920 × 1080 | The title, the computer's fighters at it behind. |
| `screenshot-2-secchia.png` | 1920 × 1080 | La Secchia: the bucket carried away from the mid-field well. |
| `screenshot-3-zappolino.png` | 1920 × 1080 | Zappolino 1325: Modena at Bologna's well, the castle above. |
| `screenshot-4-corsa.png` | 1920 × 1080 | La corsa alla secchia: the fight at the well before Porta San Felice. |
| `screenshot-5-fighters.png` | 1920 × 1080 | The five fighters of each side, posed: standard, spear, pavise, crossbow, knights. |
| `screenshot-6-phone.png` | 1920 × 1080 | Three phone screens (390 × 844): the title, a match, the chase in English. |
| `screenshot-7-bologna.png` | 1920 × 1080 | Porta San Felice in 1325: the palisade, the brick gates, the well, Bologna's houses and towers. |
| `listing.md` | | The store text in Italian and English, credits and licences, the classification. |

No preview video: headless software rendering gives two or three frames a second, which would
record as a slideshow. A trailer wants a real GPU (record the browser on a desktop).

## Where each goes

**Wavedash** (Developer Portal): cover `cover.png`; screenshots 1 to 7 in order; description,
genre and tags from `listing.md`. The game id goes in `wavedash.toml` (empty now) or the
repository variable `WAVEDASH_GAME_ID_ZAPPOLINO`.

**itch.io** (Edit game): cover `itch-cover.png`; banner `itch-banner.png`; the seven screenshots;
the long description and credits; the classification from `listing.md`; the HTML5 build pushed
by `tools/itch.sh` (`sirmmo/zappolino:html5`), "This file will be played in the browser",
viewport 1280 × 720, mobile friendly, fullscreen button. The game needs WebGL 2.

## Making them again

```sh
sh tools/export.sh build/web
(cd build/web && python3 -m http.server 8931 --bind 127.0.0.1) &
# in a folder with playwright@1.49.1 installed, in mcr.microsoft.com/playwright:v1.49.1-noble:
node tools/store/capture.mjs http://127.0.0.1:8931/index.html raw
node tools/store/compose.mjs raw . store
```
