// Captures the raw frames for the store art from a served build of the game (Playwright, WebGL
// through SwiftShader: slow, so the matches run with big simulation steps, ?maxdt=0.5).
//   node tools/store/capture.mjs <base url> <out dir> [names...]
import { chromium } from 'playwright';
const [base, out, ...only] = process.argv.slice(2);
const SHOTS = [
  // name, query, wait (ms), width, height, phone
  ['title', 'maxdt=0.4', 80000, 1920, 1080],
  ['attract', 'noui=1&maxdt=0.4', 90000, 1920, 1080],
  ['cover', 'play=corsa&team=modena&cls=fante&spectate=11&nohud=1&maxdt=0.5', 120000, 1920, 1080],
  ['secchia', 'play=secchia&team=modena&cls=fante&spectate=13&maxdt=0.5', 100000, 1920, 1080],
  ['zappolino', 'play=zappolino&team=bologna&cls=balestriere&spectate=17&maxdt=0.5', 110000, 1920, 1080],
  ['corsa', 'play=corsa&team=modena&cls=cavaliere&spectate=15&maxdt=0.5', 110000, 1920, 1080],
  ['fighters', 'showcase=2', 30000, 1920, 1080],
  ['bologna', 'attract=corsa&noui=1&look=118,0,0,10,26,4', 60000, 1920, 1080],
  ['phone-game', 'play=secchia&team=bologna&cls=pavesaro&maxdt=0.4', 50000, 390, 844, true],
  ['phone-title', 'maxdt=0.4', 40000, 390, 844, true],
  ['phone-corsa', 'play=corsa&team=modena&cls=fante&lang=en&maxdt=0.5', 60000, 390, 844, true],
];
const todo = SHOTS.filter((s) => !only.length || only.includes(s[0]));
const one = async ([name, q, wait, w, h, phone]) => {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const ctx = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: !!phone, isMobile: !!phone, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  await page.goto(`${base}?${q}`);
  await page.waitForTimeout(wait);
  await page.screenshot({ path: `${out}/raw-${name}.png`, timeout: 180000 });
  console.log('captured', name);
  await browser.close();
};
// Three at a time: software WebGL is heavy.
for (let i = 0; i < todo.length; i += 3) await Promise.all(todo.slice(i, i + 3).map(one));
