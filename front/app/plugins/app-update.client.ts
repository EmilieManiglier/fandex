import { toast } from '@yusufceng1z/ding-vue';

// Coming back to the app checks for a new deployment at most once a minute
const FOREGROUND_CHECK_INTERVAL = 60_000;

export default defineNuxtPlugin((nuxtApp) => {
  if (import.meta.dev) return;

  const config = useRuntimeConfig();
  const router = useRouter();
  let updateAvailable = false;
  let lastCheck = 0;

  function onUpdateAvailable() {
    if (updateAvailable) return;

    updateAvailable = true;
    toast.info('Une nouvelle version de Fandex est disponible', {
      description: 'Elle sera chargée à votre prochain changement de page.',
      action: { label: 'Recharger', onClick: () => window.location.reload() }
    });
  }

  async function checkLatestBuild() {
    try {
      const response = await fetch(`${config.app.buildAssetsDir}builds/latest.json`, {
        cache: 'no-store'
      });
      if (!response.ok) return;

      const { id } = (await response.json()) as { id?: string };
      if (id && id !== config.app.buildId) onUpdateAvailable();
    } catch {
      // Offline or deployment in progress: checked again on the next return to the app
    }
  }

  // Nuxt checks for a new deployment every hour, but its timer is frozen while the PWA is in the background:
  // a PWA resumed days later would keep running the old version
  nuxtApp.hook('app:manifest:update', onUpdateAvailable);

  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState !== 'visible' || updateAvailable) return;
    if (Date.now() - lastCheck < FOREGROUND_CHECK_INTERVAL) return;

    lastCheck = Date.now();
    checkLatestBuild();
  });

  // The new version is loaded on the next page change, where nothing being typed can be lost.
  // Query changes are skipped: the catalogue filters and search update it while the user types.
  router.beforeEach((to, from) => {
    if (!updateAvailable || to.path === from.path) return;

    const href = router.resolve(to).href;

    // Back and forward have already changed the URL: aborting them would make the router step back in
    // history and cancel the page load, so the target page is reloaded in place instead
    if (new URL(href, window.location.origin).pathname === window.location.pathname) {
      window.location.reload();
      return;
    }

    window.location.assign(href);
    return false;
  });
});
