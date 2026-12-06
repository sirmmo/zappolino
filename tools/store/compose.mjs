// Composes the store art from the raw frames (tools/store/capture.mjs): the cover, itch.io's
// cover and banners, the screenshots and the phones' composite, with the game's own fonts.
//   node tools/store/compose.mjs <raw dir> <repo root> <out dir>
import { chromium } from 'playwright';
import { readFileSync } from 'node:fs';
const [raw, root, out] = process.argv.slice(2);
const b64 = (p) => readFileSync(p).toString('base64');
const img = (n) => `data:image/png;base64,${b64(`${raw}/raw-${n}.png`)}`;
const font = (f) => `data:font/ttf;base64,${b64(`${root}/assets/fonts/${f}`)}`;
const css = `
@font-face { font-family: Fell; src: url(${font('IMFeENsc28P.ttf')}); }
@font-face { font-family: FellIt; src: url(${font('IMFeENit28P.ttf')}); }
@font-face { font-family: Alegreya; src: url(${font('Alegreya.ttf')}); }
* { margin: 0; padding: 0; box-sizing: border-box; }
body { width: 100vw; height: 100vh; overflow: hidden; background: #2a1d12; font-family: Alegreya, serif; }
.bg { position: absolute; inset: 0; background-size: cover; background-position: center; }
.shade { position: absolute; inset: 0; background: linear-gradient(180deg, rgba(20,12,6,0.55) 0%, rgba(20,12,6,0) 45%, rgba(20,12,6,0) 70%, rgba(20,12,6,0.6) 100%); }
.logo { position: absolute; left: 0; right: 0; text-align: center; color: #f6e7c8; font-family: Fell; letter-spacing: 0.03em;
  text-shadow: 0 0.04em 0.12em rgba(0,0,0,0.8), 0 0 0.6em rgba(0,0,0,0.5); }
.sub { font-family: FellIt; color: #f0c96a; text-shadow: 0 2px 8px rgba(0,0,0,0.85); }
.arms { display: inline-block; vertical-align: middle; border: 0.06em solid #1d130a; border-radius: 0.04em 0.04em 0.4em 0.4em; }
.bo { background: linear-gradient(90deg, transparent 40%, #c41a1a 40%, #c41a1a 60%, transparent 60%), linear-gradient(0deg, #f2efe6 36%, #c41a1a 36%, #c41a1a 54%, #f2efe6 54%); }
.mo { background: linear-gradient(90deg, transparent 40%, #1f408f 40%, #1f408f 60%, transparent 60%), linear-gradient(0deg, #f3c225 36%, #1f408f 36%, #1f408f 54%, #f3c225 54%); }
.cap { position: absolute; left: 40px; bottom: 34px; color: #f6e7c8; font-family: FellIt; font-size: 38px; text-shadow: 0 2px 8px #000; }
.phones { position: absolute; inset: 0; display: flex; gap: 60px; align-items: center; justify-content: center; }
.phone { width: 390px; height: 844px; border-radius: 46px; border: 14px solid #15100b; box-shadow: 0 20px 60px rgba(0,0,0,0.6); overflow: hidden; transform: scale(0.98); }
.phone img { width: 100%; height: 100%; display: block; }
`;
const logo = (size, top, sub = true) => `<div class="logo" style="top:${top}px;font-size:${size}px">
  <span class="arms bo" style="width:${size * 0.55}px;height:${size * 0.68}px"></span>
  Zappolino 1325
  <span class="arms mo" style="width:${size * 0.55}px;height:${size * 0.68}px"></span>
  ${sub ? `<div class="sub" style="font-size:${size * 0.42}px;margin-top:${size * 0.05}px">La secchia rapita</div>` : ''}</div>`;
const PAGES = [
  ['cover.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('cover')})"></div><div class="shade"></div>${logo(150, 70)}`],
  ['itch-cover.png', 630, 500, `<div class="bg" style="background-image:url(${img('fighters')});background-position:45% 60%"></div><div class="shade"></div>${logo(62, 22)}`],
  ['itch-banner.png', 1920, 600, `<div class="bg" style="background-image:url(${img('cover')});background-position:center 60%"></div><div class="shade"></div>${logo(140, 150)}`],
  ['itch-banner-960.png', 960, 300, `<div class="bg" style="background-image:url(${img('cover')});background-position:center 60%"></div><div class="shade"></div>${logo(70, 75)}`],
  ['screenshot-1-title.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('title')})"></div>`],
  ['screenshot-2-secchia.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('secchia')})"></div>`],
  ['screenshot-3-zappolino.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('zappolino')})"></div>`],
  ['screenshot-4-corsa.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('corsa')})"></div>`],
  ['screenshot-5-fighters.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('fighters')})"></div><div class="cap">Bologna e Modena: alfieri, fanti, pavesari, balestrieri, cavalieri</div>`],
  ['screenshot-7-bologna.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('bologna')})"></div><div class="cap">Porta San Felice, 1325: la palizzata, le porte in mattoni, il pozzo</div>`],
  ['screenshot-6-phone.png', 1920, 1080, `<div class="bg" style="background-image:url(${img('attract')});filter:blur(6px) brightness(0.6)"></div>
    <div class="phones"><div class="phone"><img src="${img('phone-title')}"></div><div class="phone"><img src="${img('phone-game')}"></div><div class="phone"><img src="${img('phone-corsa')}"></div></div>`],
];
const browser = await chromium.launch();
for (const [name, w, h, body] of PAGES) {
  const page = await browser.newPage({ viewport: { width: w, height: h } });
  await page.setContent(`<!doctype html><html><head><style>${css}</style></head><body>${body}</body></html>`);
  await page.waitForTimeout(400);
  await page.screenshot({ path: `${out}/${name}` });
  await page.close();
  console.log('composed', name);
}
await browser.close();
