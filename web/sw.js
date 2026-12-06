// Service worker: makes Zappolino 1325 installable and playable offline (solo; online needs the
// network). The page, the engine (index.js, index.wasm), the game's pack (index.pck), the audio
// worklets, the achievements and the icons are kept when the worker installs; afterwards pages,
// scripts and the pack are fetched from the network first, so a new deploy shows up on the next
// load (the copy is used offline), while the engine's .wasm and the images come from the cache.
// Only caches whose names start with this game's prefix are ever deleted; other sites (the
// realtime server, platforms) and non-GET requests are never touched. The Pages workflow stamps
// __BUILD__ with the commit; the Wavedash and itch.io builds have no service worker.

const BUILD = '__BUILD__';
const PREFIX = 'zappolino-';
const CACHE = `${PREFIX}${BUILD}`;
const CORE = [
  './', 'index.html', 'index.js', 'index.wasm', 'index.pck', 'index.audio.worklet.js', 'index.audio.position.worklet.js',
  'manifest.webmanifest', 'achievements.json', 'achievements-text.js', 'wavedash.js',
  'vendor/openachievements/openachievements.js', 'vendor/openachievements/openachievements.wasm',
  'icons/icon-192.png', 'icons/icon-512.png', 'icons/maskable-512.png', 'icons/apple-touch-icon.png', 'icons/favicon-32.png',
];
const STATIC = /\.(png|wasm)$/;

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(CORE);
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    for (const key of await caches.keys()) {
      if (key.startsWith(PREFIX) && key !== CACHE) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});

const inScope = (url) => {
  const scope = new URL(self.registration.scope);
  return url.origin === scope.origin && url.pathname.startsWith(scope.pathname);
};

self.addEventListener('fetch', (event) => {
  const req = event.request;
  const url = new URL(req.url);
  if (req.method !== 'GET' || !inScope(url)) return;
  event.respondWith(STATIC.test(url.pathname) ? cacheFirst(req) : networkFirst(req));
});

async function cacheFirst(req) {
  const hit = await caches.match(req);
  return hit || refresh(req);
}

async function networkFirst(req) {
  try {
    return await refresh(req);
  } catch (err) {
    const hit = await caches.match(req, { ignoreSearch: req.mode === 'navigate' });
    if (hit) return hit;
    throw err;
  }
}

async function refresh(req) {
  const res = await fetch(req);
  if (res.ok && res.type === 'basic') {
    const copy = res.clone();
    caches.open(CACHE).then((c) => c.put(req, copy));
  }
  return res;
}
