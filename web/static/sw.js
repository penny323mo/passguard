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
      // Installations older than v1.8.28 hold an updater that can fail for good: when the host moves on, and in v1.8.27 always in Safari. They get today's page script, whose game interface is the same; without a line the old one still starts.
      if (key === scope.href + 'boot.js' && !await caches.match(scope.href + '__updater2', { cacheName: name })) {
        try { const r = await Promise.race([fetch(key + '?rescue', { cache: 'no-store' }), new Promise((_, no) => setTimeout(no, 5000))]); if (r.ok) return r; } catch {}
      }
      const hit = await caches.match(key, { cacheName: name });
      if (hit) return hit;
    }
    return fetch(e.request);
  })());
});
