// Fired by Chromium browsers only, when the site meets their install criteria
export type BeforeInstallPromptEvent = Event & {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
};

// Filled on the client only by the pwa plugin, so the state is never shared between SSR requests.
// The event is kept at module level as it can fire before any component is mounted.
const installPrompt = shallowRef<BeforeInstallPromptEvent | null>(null);
const installed = ref(false);

export function capturePwaInstallPrompt(event: BeforeInstallPromptEvent) {
  installPrompt.value = event;
}

export function markPwaInstalled() {
  installPrompt.value = null;
  installed.value = true;
}

export function usePwaInstall() {
  // Read once mounted: the server cannot know how the page is displayed
  const isStandalone = ref(false);

  onMounted(() => {
    isStandalone.value =
      window.matchMedia('(display-mode: standalone)').matches ||
      (navigator as Navigator & { standalone?: boolean }).standalone === true;
  });

  const canPromptInstall = computed(() => installPrompt.value !== null);
  const isInstalled = computed(() => installed.value || isStandalone.value);

  async function promptInstall() {
    const event = installPrompt.value;
    if (!event) return false;

    await event.prompt();
    const { outcome } = await event.userChoice;
    // A prompt can only be shown once, the browser fires a new event if it can be shown again
    installPrompt.value = null;

    return outcome === 'accepted';
  }

  return { canPromptInstall, isInstalled, isStandalone, promptInstall };
}
