// Fired by Chromium browsers only, when the site meets their install criteria
export type BeforeInstallPromptEvent = Event & {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
};

// Lets the server leave out the install invitations once the app is installed on the device
export const APP_INSTALLED_COOKIE = 'fandex-app-installed';
export const APP_INSTALLED_COOKIE_OPTIONS = {
  maxAge: 60 * 60 * 24 * 365,
  sameSite: 'lax'
} as const;

// Must match the query of the `start_url` of the manifest
const APP_SOURCE_QUERY = 'pwa';

// Filled on the client only by the pwa plugin, so the state is never shared between SSR requests.
// The event is kept at module level as it can fire before any component is mounted.
const installPrompt = shallowRef<BeforeInstallPromptEvent | null>(null);
const installedInTab = ref(false);

export function capturePwaInstallPrompt(event: BeforeInstallPromptEvent) {
  installPrompt.value = event;
}

export function markPwaInstalled() {
  installPrompt.value = null;
  installedInTab.value = true;
}

export function isStandaloneDisplay() {
  return (
    window.matchMedia('(display-mode: standalone)').matches ||
    (navigator as Navigator & { standalone?: boolean }).standalone === true
  );
}

export function usePwaInstall() {
  const route = useRoute();
  const installedCookie = useCookie<boolean>(APP_INSTALLED_COOKIE, APP_INSTALLED_COOKIE_OPTIONS);

  // Read once mounted: the server cannot know how the page is displayed
  const isStandalone = ref(false);

  onMounted(() => {
    isStandalone.value = isStandaloneDisplay();
  });

  const canPromptInstall = computed(() => installPrompt.value !== null);
  // Installed from this tab: the browser stays opened, the app is on the home screen
  const justInstalled = readonly(installedInTab);
  // Known on the server too thanks to the cookie and the query of the start url
  const isInstalled = computed(
    () =>
      installedCookie.value === true ||
      route.query.source === APP_SOURCE_QUERY ||
      installedInTab.value ||
      isStandalone.value
  );

  async function promptInstall() {
    const event = installPrompt.value;
    if (!event) return false;

    // A prompt can only be shown once: consumed before awaiting so that a double click does not
    // show it again. The browser fires a new event if it can be shown later.
    installPrompt.value = null;

    try {
      await event.prompt();
      const { outcome } = await event.userChoice;
      return outcome === 'accepted';
    } catch {
      return false;
    }
  }

  return { canPromptInstall, isInstalled, isStandalone, justInstalled, promptInstall };
}
