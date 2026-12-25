// Serves the last completely installed version. boot.js downloads and verifies versions; this file only reads them.
const P = 'pg:' + new URL(self.registration.scope).pathname + ':';
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url), scope = new URL(self.registration.scope);
  if (e.request.method !== 'GET' || u.origin !== scope.origin || !u.pathname.startsWith(scope.pathname) || /(version\.json|sw\.js)$/.test(u.pathname) || e.request.cache === 'no-store') return;
  e.respondWith((async () => {
    const a = await caches.match(scope.href + '__active', { cacheName: P + 'meta' });
    if (a) {
      const name = P + await a.text();
      const key = e.request.mode === 'navigate' ? scope.href + 'index.html' : u.origin + u.pathname;
      const hit = await caches.match(key, { cacheName: name });
      if (hit) return hit;
    }
    return fetch(e.request);
  })());
});
