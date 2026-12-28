// Fandex service worker: makes the site installable and shows a friendly page when offline.
// Bump the version to drop the caches of the previous one on activation.
const VERSION = 'v1';
const STATIC_CACHE = `fandex-static-${VERSION}`;
const OFFLINE_URL = '/offline.html';
// Rendered without SSR, it shows a loader at once and lets the app load the page in the browser
const PWA_SHELL_URL = '/pwa-shell';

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

async function deleteOldCaches() {
  const keys = await caches.keys();
  await Promise.all(keys.filter((key) => key !== STATIC_CACHE).map((key) => caches.delete(key)));
}

self.addEventListener('activate', (event) => {
  event.waitUntil(
    Promise.all([
      // Starts the page request while the service worker boots, instead of after
      self.registration.navigationPreload?.enable(),
      deleteOldCaches()
    ]).then(() => self.clients.claim())
  );
});

// Pages are never cached: they may hold the data of a signed in user and reference build assets
// that a new deployment removes. The offline page is served when the network is unreachable.
async function networkOrOffline(fetchPage) {
  try {
    return await fetchPage();
  } catch {
    return (
      (await caches.match(OFFLINE_URL)) ??
      new Response('Vous êtes hors ligne.', {
        status: 503,
        headers: { 'content-type': 'text/plain; charset=utf-8' }
      })
    );
  }
}

// The launch of the installed app, as set by the start_url of the manifest
function isPwaLaunch(url) {
  return url.pathname === '/' && url.searchParams.get('source') === 'pwa';
}

// Serves the cached file at once and refreshes it in the background, so that a new logo shows up
// on the next visit without bumping the version
async function staleWhileRevalidate(event) {
  const cache = await caches.open(STATIC_CACHE);
  const cached = await cache.match(event.request);

  const refresh = fetch(event.request)
    .then((response) => {
      if (response.ok) cache.put(event.request, response.clone());
      return response;
    })
    .catch(() => cached);

  if (!cached) return refresh;

  event.waitUntil(refresh);
  return cached;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);

  // The API, the images, the build assets and every other origin are left to the browser
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;

  if (request.mode === 'navigate' && isPwaLaunch(url)) {
    // The preloaded SSR page is not used, it is awaited so that the browser does not report it as cancelled
    if (event.preloadResponse) event.waitUntil(event.preloadResponse.catch(() => undefined));
    event.respondWith(
      networkOrOffline(async () => {
        const shell = await fetch(PWA_SHELL_URL);
        // Falls back to the SSR page rather than showing an error
        return shell.ok ? shell : fetch(request);
      })
    );
    return;
  }

  if (request.mode === 'navigate') {
    event.respondWith(
      networkOrOffline(async () => (await event.preloadResponse) ?? fetch(request))
    );
    return;
  }

  if (PRECACHED_URLS.includes(url.pathname)) {
    event.respondWith(staleWhileRevalidate(event));
  }
});
