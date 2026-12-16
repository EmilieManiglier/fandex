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
const { listsCount } = useListsCount();
const { isHeaderHidden, trackScroll, revealHeader } = useHeaderVisibility();
const header = useTemplateRef('header');

trackScroll(header);

// The logo leads home: only the main sections are listed next to it
const navLinks = computed(() => [
  { to: ROUTES.catalogue, label: 'Catalogue', badge: null },
  ...(currentUser.value
    ? [{ to: ROUTES.profileLists, label: 'Mes listes', badge: listsCount.value }]
    : [])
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
    class="bg-surface-elevated fixed top-0 right-0 left-0 z-50 transition-transform duration-300"
    :class="{ 'max-lg:-translate-y-full': isHeaderHidden }"
    @focusin="revealHeader"
  >
    <nav
      class="border-border app-container flex max-w-screen items-center justify-between border-b py-2 md:gap-4 xl:gap-8"
    >
      <NuxtLink :to="ROUTES.home" class="font-title text-lg font-bold uppercase lg:text-xl">
        Fandex
      </NuxtLink>

      <ul class="hidden items-center gap-2 lg:flex">
        <li v-for="link in navLinks" :key="link.to">
          <UButton
            :to="link.to"
            variant="ghost"
            :color="isLinkActive(link.to) ? 'primary' : 'neutral'"
            class="gap-2 text-sm whitespace-nowrap"
          >
            {{ link.label }}
            <span
              v-if="link.badge"
              class="bg-secondary text-ink min-w-5 rounded-full px-1.5 text-center text-xs leading-5 font-bold"
            >
              {{ link.badge }}
              <span class="sr-only">listes</span>
            </span>
          </UButton>
        </li>
      </ul>

      <div class="flex grow items-center justify-end gap-4 lg:gap-6">
        <UButton
          color="neutral"
          variant="ghost"
          icon="lucide:search"
          class="shrink-0 lg:hidden"
          :ui="{ base: 'rounded-full w-12 h-12' }"
          aria-label="Ouvrir la recherche"
          aria-haspopup="dialog"
          @click="mobileSearchOpen = true"
        />

        <NavigationSearchBar
          ref="desktopSearchBar"
          class="hidden max-w-xl lg:block"
          show-shortcut-hint
        />

        <ThemeToggle />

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
