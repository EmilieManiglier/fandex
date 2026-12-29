import {
  APP_INSTALLED_COOKIE,
  APP_INSTALLED_COOKIE_OPTIONS,
  type BeforeInstallPromptEvent
} from '~/composables/usePwaInstall';

export default defineNuxtPlugin(() => {
  const installedCookie = useCookie<boolean>(APP_INSTALLED_COOKIE, APP_INSTALLED_COOKIE_OPTIONS);

  if (isStandaloneDisplay()) installedCookie.value = true;

  // Replaces the browser mini-infobar with the install buttons of the site
  window.addEventListener('beforeinstallprompt', (event) => {
    event.preventDefault();
    capturePwaInstallPrompt(event as BeforeInstallPromptEvent);
  });

  window.addEventListener('appinstalled', () => {
    markPwaInstalled();
    installedCookie.value = true;
    trackEvent('pwa-installed');
  });

  // Kept out of development, where caching would get in the way of hot reloading
  if (import.meta.dev || !('serviceWorker' in navigator)) return;

  navigator.serviceWorker.register('/sw.js').catch((error) => {
    console.error('Failed to register the service worker:', error);
  });
});
