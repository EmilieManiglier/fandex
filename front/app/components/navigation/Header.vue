<script lang="ts" setup>
import { storeToRefs } from 'pinia';
import { ROUTES } from '~/constants/routeNames';
import { useAuthStore } from '~/stores/auth';

const route = useRoute();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { $viewport } = useNuxtApp();

const mobileSearchOpen = ref(false);
const accountSheetOpen = ref(false);
const desktopSearchBar = useTemplateRef('desktopSearchBar');

const isMobile = computed(() => $viewport.isLessThan('desktop'));
const { isHeaderHidden, trackScroll, revealHeader } = useHeaderVisibility();
const header = useTemplateRef('header');

trackScroll(header);

// The logo leads home: only the main sections are listed next to it
const navLinks = computed(() => [
  { to: ROUTES.catalogue, label: 'Catalogue' },
  ...(currentUser.value ? [{ to: ROUTES.profileLists, label: 'Mes listes' }] : [])
]);

// Cmd + K on macOS, Ctrl + K on other OS (handled by Nuxt UI)
defineShortcuts({
  meta_k: {
    usingInput: true,
    handler: () => {
      if (isMobile.value) mobileSearchOpen.value = true;
      else desktopSearchBar.value?.focus();
    }
  }
});

function isLinkActive(path: string): boolean {
  if (path === ROUTES.home) return route.path === path;

  return route.path === path || route.path.startsWith(`${path}/`);
}
</script>

<template>
  <header
    ref="header"
    class="bg-surface-elevated border-border fixed top-0 right-0 left-0 z-50 border-b pt-[env(safe-area-inset-top)] transition-transform duration-300"
    :class="{ 'max-lg:translate-y-[calc(env(safe-area-inset-top)-100%)]': isHeaderHidden }"
    @focusin="revealHeader"
  >
    <nav class="app-container flex items-center justify-between py-2 md:gap-4 xl:gap-8">
      <NavigationLogo class="h-6 lg:h-7" />

      <ul class="hidden items-center gap-2 lg:flex">
        <li v-for="link in navLinks" :key="link.to">
          <UButton
            :to="link.to"
            variant="ghost"
            :color="isLinkActive(link.to) ? 'primary' : 'neutral'"
            class="text-sm whitespace-nowrap"
          >
            {{ link.label }}
          </UButton>
        </li>
      </ul>

      <div class="flex grow items-center justify-end gap-4 lg:gap-6">
        <NavigationSearchBar
          ref="desktopSearchBar"
          class="hidden max-w-xl lg:block"
          show-shortcut-hint
        />

        <NavigationNotificationBell />

        <ThemeToggle v-if="!currentUser" />

        <div class="hidden lg:block">
          <UserDropdown v-if="currentUser" />
          <UButton v-else :to="ROUTES.login" color="primary" class="whitespace-nowrap">
            Se connecter
          </UButton>
        </div>
      </div>
    </nav>
  </header>

  <NavigationMobileTabBar
    :account-open="accountSheetOpen"
    @open-search="mobileSearchOpen = true"
    @open-account="accountSheetOpen = true"
  />
  <NavigationMobileSearch v-model:open="mobileSearchOpen" />
  <NavigationAccountSheet v-if="currentUser" v-model:open="accountSheetOpen" />
</template>
