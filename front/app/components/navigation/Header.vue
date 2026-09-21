<script lang="ts" setup>
import { storeToRefs } from 'pinia';
import { ROUTES } from '~/constants/routeNames';
import { useAuthStore } from '~/stores/auth';

const route = useRoute();
const router = useRouter();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { $viewport } = useNuxtApp();

const searchBarVisible = ref(false);
const searchTerm = ref('');

const isMobile = computed(() => $viewport.isLessThan('desktop'));
const navLinks = computed(() => {
  const links = [
    { to: ROUTES.home, label: 'Accueil', icon: 'lucide:house' },
    { to: ROUTES.catalogue, label: 'Catalogue', icon: 'ion:library' }
  ];

  if (currentUser.value) {
    links.push(
      { to: ROUTES.profileLists, label: 'Mes listes', icon: 'lucide:book-marked' },
      { to: ROUTES.profileIndex, label: 'Mon profil', icon: 'lucide:user-round' }
    );
  } else {
    links.push({ to: ROUTES.login, label: 'Se connecter', icon: 'lucide:circle-user-round' });
  }

  if (currentUser.value && currentUser.value.admin) {
    links.push({
      to: ROUTES.adminDashboard,
      label: isMobile.value ? 'Admin' : 'Admin Dashboard',
      icon: 'lucide:shield'
    });
  }

  return links;
});

function isLinkActive(path: string): boolean {
  if (path === ROUTES.home) return route.path === path;

  return route.path === path || route.path.startsWith(`${path}/`);
}

function handleSearch() {
  const search = searchTerm.value.trim();

  if (!search) return;

  if (route.path !== ROUTES.catalogue) {
    // Go to cata page with query
    router.push({ path: ROUTES.catalogue, query: { search } });
  } else {
    // Already on search page, just update query
    router.push({ query: { ...route.query, search }, replace: true });
  }

  searchTerm.value = '';
}
</script>

<template>
  <header class="bg-surface-elevated fixed top-0 right-0 left-0 z-50">
    <nav
      class="border-border app-container flex max-w-screen items-center justify-between border-b py-4 md:gap-4 xl:gap-8"
    >
      <NuxtLink :to="ROUTES.home" class="font-title text-lg font-bold uppercase lg:text-xl">
        Fandex
      </NuxtLink>

      <ul class="hidden items-center gap-4 lg:flex lg:grow">
        <li v-for="link in navLinks" :key="link.to">
          <UButton
            :to="link.to"
            :icon="isMobile ? (link.icon ?? null) : null"
            variant="ghost"
            :color="isLinkActive(link.to) ? 'primary' : 'neutral'"
            class="flex-col text-xs whitespace-nowrap xl:text-sm"
          >
            {{ link.label }}
          </UButton>
        </li>
      </ul>

      <div class="flex grow items-center justify-end gap-2 lg:gap-4">
        <UButton
          color="neutral"
          variant="outline"
          icon="lucide:search"
          class="shrink-0 lg:hidden"
          :ui="{ base: 'rounded-full w-11 h-11' }"
          @click="searchBarVisible = !searchBarVisible"
        >
          <span class="sr-only">
            {{
              searchBarVisible ? 'Cacher la barre de recherche' : 'Afficher la barre de recherche'
            }}
          </span>
        </UButton>

        <UForm class="hidden w-full items-center lg:block" @submit.prevent="handleSearch">
          <UInput
            v-model="searchTerm"
            :placeholder="'Rechercher un titre ou un contenu...'"
            icon="lucide:search"
            class="w-full"
            :ui="{ base: 'pl-10!' }"
          />
        </UForm>

        <UserDropdown v-if="currentUser" />
      </div>
    </nav>

    <Transition name="search-bar">
      <UForm
        v-if="searchBarVisible"
        class="bg-surface-elevated shadow-search absolute top-full left-0 flex max-h-20 w-full items-center overflow-hidden p-4 lg:hidden"
        @submit.prevent="handleSearch"
      >
        <UInput
          v-model="searchTerm"
          :placeholder="'Rechercher un titre ou un contenu...'"
          icon="lucide:search"
          class="w-full"
          :ui="{ base: 'pl-10!' }"
        />
      </UForm>
    </Transition>
  </header>

  <Teleport to="body">
    <ul
      class="bg-surface-light border-border shadow-menu fixed right-0 bottom-0 left-0 z-50 flex h-[calc(5rem+env(safe-area-inset-bottom))] max-w-screen items-center justify-around border-t p-2 pb-[calc(0.5rem+env(safe-area-inset-bottom))] lg:hidden"
    >
      <li v-for="link in navLinks" :key="link.to">
        <UButton
          :to="link.to"
          :icon="link.icon ?? ''"
          variant="ghost"
          :color="isLinkActive(link.to) ? 'primary' : 'neutral'"
          class="flex-col"
          size="xs"
        >
          {{ link.label }}
        </UButton>
      </li>
    </ul>
  </Teleport>
</template>

<style scoped>
.search-bar-enter-active,
.search-bar-leave-active {
  transition:
    max-height 0.25s ease,
    padding 0.25s ease,
    opacity 0.2s ease;
}

.search-bar-enter-from,
.search-bar-leave-to {
  max-height: 0;
  padding-block: 0;
  opacity: 0;
}
</style>
