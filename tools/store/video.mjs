// The store's preview video (about 35 s, 1280 x 720, VP8 WebM, no sound): the title with a match
// behind it; a match of La Secchia followed by the spectator's camera (the bucket taken and carried
// through the fighters, the hills and the villages around); the carry home and the capture; the
// historical note (Riferimento storico) in English.
//
// Headless WebGL (SwiftShader) draws two or three frames a second, which recorded live would be a
// slideshow. So the page runs on Playwright's fake clock: the clock jumps on 1/25 s, Godot draws one
// frame for it (its main loop runs on requestAnimationFrame and performance.now, both faked; a jump
// fires the frame once), and a screenshot of it becomes a frame of the video, piped into the ffmpeg
// that comes with Playwright. Slow to make (about a second a frame), smooth to watch. The waits between the
// parts (for the bucket to be taken, for the carrier to near a camp) are played off camera, with
// big steps (?maxdt=0.5, as tools/store/capture.mjs does).
//
//   sh tools/export.sh build/web && (cd build/web && python3 -m http.server 8964 --bind 127.0.0.1) &
//   docker run --rm --network host -v $PWD:/w -w /w mcr.microsoft.com/playwright:v1.49.1-noble \
//     sh -c 'npm i --no-save playwright@1.49.1 >/dev/null && URL=http://127.0.0.1:8964/index.html node tools/store/video.mjs'
// writes store/preview.webm. FFMPEG= points at another ffmpeg (it needs libvpx and the mjpeg decoder).
import { createRequire } from 'node:module';
import { readdirSync, existsSync, statSync } from 'node:fs';
import { spawn } from 'node:child_process';

const require = createRequire(`${process.env.NODE_PATH || process.cwd()}/`);
const { chromium } = require('playwright');
const base = process.env.URL || 'http://127.0.0.1:8964/index.html';
const out = process.env.OUT || 'store/preview.webm';
const FPS = 25;
const ffmpeg = process.env.FFMPEG || (() => { const root = process.env.PLAYWRIGHT_BROWSERS_PATH || '/ms-playwright'; const d = existsSync(root) && readdirSync(root).find((x) => x.startsWith('ffmpeg-')); return d ? `${root}/${d}/ffmpeg-linux` : 'ffmpeg'; })();
// The camps of La Secchia (maps/campo.json, "goals"): Bologna's, Modena's.
const GOALS = [[63.89, 13.9], [-66.93, -15.06]];

const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 } });
await ctx.clock.install();
const enc = spawn(ffmpeg, ['-loglevel', 'error', '-y', '-f', 'image2pipe', '-c:v', 'mjpeg', '-framerate', String(FPS), '-i', 'pipe:0',
  '-c:v', 'libvpx', '-b:v', '1600k', '-crf', '10', '-qmin', '4', '-qmax', '42', '-deadline', 'good', '-cpu-used', '1', '-g', '125', '-pix_fmt', 'yuv420p', '-an', out], { stdio: ['pipe', 'inherit', 'inherit'] });
let frames = 0;
const t0 = Date.now();
const log = (...a) => console.log(`[${((Date.now() - t0) / 1000).toFixed(0)} s]`, ...a);

/** Opens the game with `query`, lets it load on a clock that runs, then stops the clock. */
async function open(query) {
  const p = await ctx.newPage();
  p.on('pageerror', (e) => console.error('page error:', e.message));
  await p.goto(`${base}?${query}`);
  await p.waitForFunction(() => window.__zap, null, { timeout: 300000, polling: 1000 });
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 200));
  return p;
}
/** n frames of video: the clock moved on 1/25 s (one frame of Godot's), then a screenshot. */
async function shoot(p, n, until) {
  for (let k = 0; k < n; k++) {
    await p.clock.fastForward(1000 / FPS);
    const jpg = await p.screenshot({ type: 'jpeg', quality: 90, timeout: 120000 });
    if (!enc.stdin.write(jpg)) await new Promise((r) => enc.stdin.once('drain', r));
    frames++;
    if (k % 50 === 49) log(`${frames} frames`);
    if (until && k % 5 === 4 && (await p.evaluate(until))) return k + 1;
  }
  return n;
}
/** Plays off camera, half a second a step, until `cond(state)` holds (or `max` seconds of game time). */
async function skip(p, cond, max = 240, arg = null) {
  for (let s = 0; s < max * 2; s++) {
    await p.clock.fastForward(500);
    if (await p.evaluate(cond, arg)) return true;
  }
  return false;
}
/** Settles the camera on the new place: a second and a half of game time in small steps, unfilmed. */
async function settle(p, ms = 1500) { for (let t = 0; t < ms; t += 100) await p.clock.fastForward(100); }

// 1. The title, a computer match behind it.
let p = await open('lang=en&maxdt=0.5');
await settle(p, 3000);
log('title');
await shoot(p, 90);
await p.close();

// 2. La Secchia, the spectator's camera on the bucket: taken from the well and carried.
p = await open('play=secchia&team=modena&cls=fante&spectate=13&lang=en&maxdt=0.5');
await skip(p, () => window.__zap?.phase === 'play' && window.__zap.bucket === 'carried', 300);
await settle(p);
log('carried', await p.evaluate(() => JSON.stringify(window.__zap.bpos)));
await shoot(p, 300);

// 3. The carry home and the capture: off camera until a carrier nears a camp, then on until the score
// changes and a little after. If the bucket is dropped on the way the chase goes on, off camera.
// A carrier 12 to 30 m from a camp: a few seconds from scoring, not already on it (a bucket picked up
// beside its own camp scores at once, and would be scored off camera).
const near = (goals) => { const z = window.__zap; if (!z || z.bucket !== 'carried') return false; return goals.some(([x, y]) => { const d = Math.hypot(z.bpos[0] - x, z.bpos[1] - y); return d > 12 && d < 30; }); };
let scored = false;
for (let tries = 0; tries < 6 && !scored; tries++) {
  if (!(await skip(p, near, 400, GOALS))) break;
  const before = await p.evaluate(() => JSON.stringify(window.__zap.score));
  log('near a camp', await p.evaluate(() => JSON.stringify([window.__zap.bpos, window.__zap.score])));
  const n = await shoot(p, 375, () => window.__zap.bucket !== 'carried');
  scored = (await p.evaluate(() => JSON.stringify(window.__zap.score))) !== before;
  log(scored ? 'scored' : 'not scored', n);
  if (scored) await shoot(p, 75);
}
await p.close();

// 4. The historical note.
p = await open('reference=0&lang=en&maxdt=0.5');
await settle(p, 2000);
log('reference');
await shoot(p, 125);
await p.close();

enc.stdin.end();
await new Promise((r) => enc.on('close', r));
await browser.close();
console.log(`${out}: ${frames} frames, ${(frames / FPS).toFixed(1)} s, ${(statSync(out).size / 1e6).toFixed(1)} MB${scored ? '' : ' (no capture recorded)'}`);
