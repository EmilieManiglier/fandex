<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';

const { accountOpen = false } = defineProps<{ accountOpen?: boolean }>();
const emit = defineEmits<{ 'open-search': []; 'open-account': [] }>();

const route = useRoute();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { listsCount, fetchListsCount, setListsCount } = useListsCount();

type TabLink = { to: string; label: string; icon: string; badge?: number | null };

// Search sits in the middle, the most reachable spot for the thumb: two tabs on each side
const leftTabs: TabLink[] = [
  { to: ROUTES.home, label: 'Accueil', icon: 'lucide:house' },
  { to: ROUTES.catalogue, label: 'Catalogue', icon: 'ion:library' }
];

const rightTabs = computed<TabLink[]>(() =>
  currentUser.value
    ? [
        {
          to: ROUTES.profileLists,
          label: 'Mes listes',
          icon: 'lucide:book-marked',
          badge: listsCount.value
        }
      ]
    : [
        { to: ROUTES.login, label: 'Connexion', icon: 'lucide:log-in' },
        { to: ROUTES.register, label: 'Inscription', icon: 'lucide:user-round-plus' }
      ]
);

// Account tab gathers the profile and admin pages, except the lists which have their own tab
const isAccountActive = computed(
  () =>
    accountOpen ||
    (!isLinkActive(ROUTES.profileLists) &&
      (isLinkActive(ROUTES.profileIndex) || isLinkActive(ROUTES.adminDashboard)))
);

function isLinkActive(path: string): boolean {
  if (path === ROUTES.home) return route.path === path;

  return route.path === path || route.path.startsWith(`${path}/`);
}

function syncListsCount() {
  if (currentUser.value) fetchListsCount();
  else setListsCount(null);
}

// Client side only: during SSR the request would not carry the session cookies
onMounted(syncListsCount);
watch(currentUser, syncListsCount);
</script>

<template>
  <nav
    aria-label="Navigation principale"
    class="bg-surface-light border-border shadow-menu fixed right-0 bottom-0 left-0 z-50 border-t pb-[env(safe-area-inset-bottom)] lg:hidden"
  >
    <ul class="grid h-16 grid-cols-5 items-stretch">
      <li v-for="tab in leftTabs" :key="tab.to">
        <NavigationMobileTab v-bind="tab" :active="isLinkActive(tab.to)" />
      </li>

      <li class="relative flex justify-center">
        <button
          type="button"
          class="bg-primary-strong hover:bg-primary-strong-hover shadow-fab border-surface-light absolute -top-5 flex size-15 items-center justify-center rounded-full border-4 text-white transition-transform active:scale-95"
          aria-label="Rechercher une œuvre"
          aria-haspopup="dialog"
          @click="emit('open-search')"
        >
          <UIcon name="lucide:search" class="size-6" />
        </button>
        <span class="mt-auto pb-2 text-[0.7rem] text-gray-300" aria-hidden="true">
          Rechercher
        </span>
      </li>

      <li v-for="tab in rightTabs" :key="tab.to">
        <NavigationMobileTab v-bind="tab" :active="isLinkActive(tab.to)" />
      </li>

      <li v-if="currentUser">
        <button
          type="button"
          class="flex h-full w-full flex-col items-center justify-center gap-1 text-[0.7rem]"
          :class="isAccountActive ? 'text-primary font-bold' : 'text-gray-300'"
          aria-haspopup="dialog"
          :aria-expanded="accountOpen"
          @click="emit('open-account')"
        >
          <UserAvatar :user="currentUser" compact />
          Compte
        </button>
      </li>
    </ul>
  </nav>
</template>
