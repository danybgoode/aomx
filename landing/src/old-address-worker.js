// The first address moved to battleforlaroma.com. A phone that kept an offline copy there would open it for ever and
// never see the redirect, so on that address the new worker clears the copy, retires and sends the open game over.
if (self.location.hostname === 'battle-for-la-roma.pages.dev') {
  const only = (type, act) => self.addEventListener(type, event => { event.stopImmediatePropagation(); act(event); });
  only('install', () => self.skipWaiting());
  only('activate', event => event.waitUntil((async () => {
    await self.clients.claim();
    for (const name of await caches.keys()) await caches.delete(name);
    await self.registration.unregister();
    for (const page of await self.clients.matchAll({ type: 'window' })) {
      const from = new URL(page.url);
      await page.navigate('https://battleforlaroma.com' + from.pathname + from.search).catch(() => {});
    }
  })()));
  only('fetch', () => {});
  only('message', () => {});
}
