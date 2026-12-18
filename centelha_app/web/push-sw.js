'use strict';

// Service Worker dedicado para Web Push (Android, iOS 16.4+ PWA e Desktop)
self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(self.clients.claim());
});

self.addEventListener('push', (event) => {
  let payload = {
    title: 'A Centelha Divina',
    body: 'Você recebeu um novo comunicado da Casa.',
    route: '/notifications',
    tag: 'centelha-general',
  };

  if (event.data) {
    try {
      const parsed = event.data.json();
      payload = {
        title: parsed.title || payload.title,
        body: parsed.body || payload.body,
        route: parsed.route || payload.route,
        tag: parsed.tag || payload.tag,
      };
    } catch (_) {
      const text = event.data.text();
      if (text) {
        payload.body = text;
      }
    }
  }

  const iconUrl = new URL('icons/Icon-192.png', self.registration.scope).href;
  const badgeUrl = new URL('icons/Icon-192.png', self.registration.scope).href;

  // No iOS Safari 16.4+, todo evento `push` precisa obrigatoriamente exibir uma notificação visível.
  event.waitUntil(
    self.registration.showNotification(payload.title, {
      body: payload.body,
      icon: iconUrl,
      badge: badgeUrl,
      tag: payload.tag,
      renotify: true,
      data: {
        route: payload.route,
      },
    })
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  const route =
    (event.notification.data && event.notification.data.route) ||
    '/notifications';
  const normalizedRoute = route.startsWith('/') ? route : '/' + route;
  const targetUrl = new URL('#' + normalizedRoute, self.registration.scope).href;
  const scopePrefix = self.registration.scope;

  event.waitUntil(
    self.clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then((windowClients) => {
        for (const client of windowClients) {
          if (client.url.startsWith(scopePrefix)) {
            if ('navigate' in client) {
              return client.navigate(targetUrl).then((c) => (c ? c.focus() : undefined));
            }
            if ('focus' in client) {
              return client.focus();
            }
          }
        }
        if (self.clients.openWindow) {
          return self.clients.openWindow(targetUrl);
        }
        return undefined;
      })
  );
});
