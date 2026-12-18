(function () {
  'use strict';

  function getScopeUrl() {
    return new URL('./', document.baseURI).href;
  }

  function getSwUrl() {
    return new URL('push-sw.js', document.baseURI).href;
  }

  function detectEnvironment() {
    const ua = navigator.userAgent || '';
    const isIos =
      /iPad|iPhone|iPod/i.test(ua) ||
      (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
    const isAndroid = /Android/i.test(ua);
    const isStandalone =
      (window.matchMedia &&
        window.matchMedia('(display-mode: standalone)').matches) ||
      window.navigator.standalone === true;

    let platform = 'desktop_web';
    if (isIos) {
      platform = isStandalone ? 'ios_pwa' : 'web';
    } else if (isAndroid) {
      platform = isStandalone ? 'android_pwa' : 'android_web';
    }

    return {
      ua,
      isIos,
      isAndroid,
      isStandalone,
      needsIosInstall: isIos && !isStandalone,
      platform,
    };
  }

  function urlBase64ToUint8Array(base64String) {
    const padding = '='.repeat((4 - (base64String.length % 4)) % 4);
    const base64 = (base64String + padding)
      .replace(/-/g, '+')
      .replace(/_/g, '/');
    const rawData = window.atob(base64);
    const outputArray = new Uint8Array(rawData.length);
    for (let i = 0; i < rawData.length; ++i) {
      outputArray[i] = rawData.charCodeAt(i);
    }
    return outputArray;
  }

  function arrayBufferToBase64Url(buffer) {
    if (!buffer) return '';
    const bytes = new Uint8Array(buffer);
    let binary = '';
    for (let i = 0; i < bytes.byteLength; i++) {
      binary += String.fromCharCode(bytes[i]);
    }
    return window
      .btoa(binary)
      .replace(/\+/g, '-')
      .replace(/\//g, '_')
      .replace(/=+$/, '');
  }

  async function waitForActiveWorker(registration) {
    if (registration.active) return registration;
    const worker = registration.installing || registration.waiting;
    if (!worker) return registration;

    await new Promise((resolve) => {
      const timeout = setTimeout(resolve, 6000);
      worker.addEventListener('statechange', () => {
        if (worker.state === 'activated' || worker.state === 'redundant') {
          clearTimeout(timeout);
          resolve();
        }
      });
    });
    return registration;
  }

  async function ensureServiceWorker() {
    if (!('serviceWorker' in navigator)) {
      throw new Error('Service Worker não suportado neste navegador.');
    }
    const scope = new URL('./', document.baseURI).pathname;
    const swUrl = getSwUrl();
    const reg = await navigator.serviceWorker.register(swUrl, { scope });
    return await waitForActiveWorker(reg);
  }

  async function getState() {
    const env = detectEnvironment();
    const hasSw = 'serviceWorker' in navigator;
    const hasNotification = 'Notification' in window;
    const hasPushManager = 'PushManager' in window;
    const supported = hasSw && hasNotification && hasPushManager;
    const permission = hasNotification ? Notification.permission : 'unsupported';

    let subscribed = false;
    let endpoint = null;

    if (supported) {
      try {
        const reg = await navigator.serviceWorker.getRegistration(getScopeUrl());
        if (reg && reg.pushManager) {
          const sub = await reg.pushManager.getSubscription();
          if (sub) {
            subscribed = true;
            endpoint = sub.endpoint;
          }
        }
      } catch (_) {}
    }

    return JSON.stringify({
      supported,
      permission,
      isIos: env.isIos,
      isAndroid: env.isAndroid,
      isStandalone: env.isStandalone,
      needsIosInstall: env.needsIosInstall,
      subscribed,
      endpoint,
      platform: env.platform,
      userAgent: env.ua,
    });
  }

  async function subscribe(vapidPublicKey) {
    const env = detectEnvironment();
    if (env.needsIosInstall) {
      return JSON.stringify({
        ok: false,
        error:
          'No iPhone/iPad, adicione o app à Tela de Início e abra pelo ícone instalado para ativar as notificações.',
        permission: 'default',
      });
    }

    if (
      !('serviceWorker' in navigator) ||
      !('Notification' in window) ||
      !('PushManager' in window)
    ) {
      return JSON.stringify({
        ok: false,
        error: 'Este navegador não suporta notificações Web Push.',
        permission: 'unsupported',
      });
    }

    if (!vapidPublicKey || !vapidPublicKey.trim()) {
      return JSON.stringify({
        ok: false,
        error: 'Chave pública VAPID não configurada no aplicativo.',
        permission: Notification.permission,
      });
    }

    try {
      // No iOS Safari, Notification.requestPermission() deve ser chamado diretamente no clique do usuário
      let permission = Notification.permission;
      if (permission !== 'granted') {
        permission = await Notification.requestPermission();
      }
      if (permission !== 'granted') {
        return JSON.stringify({
          ok: false,
          error:
            permission === 'denied'
              ? 'As notificações estão bloqueadas nas configurações do navegador/aparelho.'
              : 'Permissão de notificações não concedida.',
          permission,
        });
      }

      const registration = await ensureServiceWorker();
      const applicationServerKey = urlBase64ToUint8Array(vapidPublicKey.trim());

      let subscription = await registration.pushManager.getSubscription();
      if (subscription) {
        // Se a subscription existente foi criada com outra chave VAPID, renova
        const existingKey = subscription.options && subscription.options.applicationServerKey;
        if (existingKey) {
          const existingB64 = arrayBufferToBase64Url(existingKey);
          if (existingB64 && existingB64 !== vapidPublicKey.trim()) {
            await subscription.unsubscribe();
            subscription = null;
          }
        }
      }

      if (!subscription) {
        subscription = await registration.pushManager.subscribe({
          userVisibleOnly: true,
          applicationServerKey,
        });
      }

      const rawJson = subscription.toJSON ? subscription.toJSON() : null;
      const p256dh =
        (rawJson && rawJson.keys && rawJson.keys.p256dh) ||
        arrayBufferToBase64Url(subscription.getKey('p256dh'));
      const auth =
        (rawJson && rawJson.keys && rawJson.keys.auth) ||
        arrayBufferToBase64Url(subscription.getKey('auth'));

      if (!subscription.endpoint || !p256dh || !auth) {
        return JSON.stringify({
          ok: false,
          error: 'O navegador não retornou as chaves de criptografia do push.',
          permission,
        });
      }

      return JSON.stringify({
        ok: true,
        endpoint: subscription.endpoint,
        p256dh,
        auth,
        platform: env.platform,
        userAgent: env.ua,
        permission,
      });
    } catch (err) {
      return JSON.stringify({
        ok: false,
        error: (err && err.message) || String(err),
        permission: 'Notification' in window ? Notification.permission : 'unsupported',
      });
    }
  }

  async function unsubscribe() {
    try {
      if (!('serviceWorker' in navigator)) {
        return JSON.stringify({ ok: true, endpoint: null });
      }
      const reg = await navigator.serviceWorker.getRegistration(getScopeUrl());
      if (!reg || !reg.pushManager) {
        return JSON.stringify({ ok: true, endpoint: null });
      }
      const sub = await reg.pushManager.getSubscription();
      if (!sub) {
        return JSON.stringify({ ok: true, endpoint: null });
      }
      const endpoint = sub.endpoint;
      await sub.unsubscribe();
      return JSON.stringify({ ok: true, endpoint });
    } catch (err) {
      return JSON.stringify({
        ok: false,
        error: (err && err.message) || String(err),
      });
    }
  }

  async function showLocalNotification(title, body, route) {
    try {
      if (!('Notification' in window) || Notification.permission !== 'granted') {
        return JSON.stringify({
          ok: false,
          error: 'Ative as notificações primeiro.',
        });
      }
      const reg = await ensureServiceWorker();
      const iconUrl = new URL('icons/Icon-192.png', reg.scope).href;
      await reg.showNotification(title || 'A Centelha Divina', {
        body: body || 'Notificação de teste ativa neste aparelho.',
        icon: iconUrl,
        badge: iconUrl,
        tag: 'centelha-local-test',
        data: { route: route || '/notifications' },
      });
      return JSON.stringify({ ok: true });
    } catch (err) {
      return JSON.stringify({
        ok: false,
        error: (err && err.message) || String(err),
      });
    }
  }

  // Pré-registra o Service Worker silenciosamente ao carregar o PWA
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', function () {
      ensureServiceWorker().catch(function () {});
    });
  }

  window.centelhaPush = {
    getState,
    subscribe,
    unsubscribe,
    showLocalNotification,
  };
})();
