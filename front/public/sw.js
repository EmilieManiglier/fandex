// Fandex service worker: makes the site installable and shows a friendly page when offline.
// Bump the version to drop the caches of the previous one on activation.
const VERSION = 'v1';
const STATIC_CACHE = `fandex-static-${VERSION}`;
const OFFLINE_URL = '/offline.html';

const PRECACHED_URLS = [
  OFFLINE_URL,
  '/favicon.ico',
  '/android-chrome-192x192.png',
  '/android-chrome-512x512.png',
  '/apple-touch-icon.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(STATIC_CACHE)
      .then((cache) => cache.addAll(PRECACHED_URLS))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(keys.filter((key) => key !== STATIC_CACHE).map((key) => caches.delete(key)))
      )
      .then(() => self.clients.claim())
  );
});

// Pages are never cached: they may hold the data of a signed in user and reference build assets
// that a new deployment removes. The offline page is served when the network is unreachable.
async function networkOrOffline(request) {
  try {
    return await fetch(request);
  } catch {
    return caches.match(OFFLINE_URL);
  }
}

async function cacheFirst(request) {
  return (await caches.match(request)) ?? fetch(request);
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);

  // The API, the images, the build assets and every other origin are left to the browser
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;

  if (request.mode === 'navigate') {
    event.respondWith(networkOrOffline(request));
    return;
  }

  if (PRECACHED_URLS.includes(url.pathname)) {
    event.respondWith(cacheFirst(request));
  }
});
