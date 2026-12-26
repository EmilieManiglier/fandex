<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Profil',
  ogTitle: 'Fandex - Profil',
  description:
    'Définissez vos préférences, retrouvez vos listes et suivez vos oeuvres préférées sur Fandex.',
  ogDescription:
    'Définissez vos préférences, retrouvez vos listes et suivez vos oeuvres préférées sur Fandex.'
});

const route = useRoute();
const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);
const breadcrumbLabel = useBreadcrumbLabel();

if (!currentUser.value) {
  throw createError({ status: 404, fatal: true });
}

const menuItems = [
  { label: 'Mon profil', icon: 'lucide:user-round', path: ROUTES.profileIndex },
  { label: 'Mes favoris', icon: 'lucide:heart', path: ROUTES.profileFavorites },
  { label: 'Mes listes', icon: 'lucide:book-marked', path: ROUTES.profileLists },
  { label: 'Mes statistiques', icon: 'lucide:chart-pie', path: ROUTES.profileStatistics },
  { label: 'Mes préférences', icon: 'lucide:settings', path: ROUTES.profilePreferences },
  { label: 'Sécurité et données', icon: 'lucide:shield-check', path: ROUTES.profileSecurity }
];

const { isHeaderHidden } = useHeaderVisibility();

const currentMenuItem = computed(() =>
  menuItems.find(
    (item) =>
      route.path === item.path ||
      (item.path !== ROUTES.profileIndex && route.path.startsWith(`${item.path}/`))
  )
);

const tabItems = computed(() =>
  menuItems.map((item) => ({
    label: item.label,
    icon: item.icon,
    to: item.path,
    exact: true,
    active: item === currentMenuItem.value
  }))
);
const tabsScroller = useTemplateRef('tabsScroller');
const { fadeStyle } = useScrollFade(tabsScroller);

function centerActiveTab(behavior: ScrollBehavior) {
  const scroller = tabsScroller.value;
  const activeIndex = menuItems.findIndex((item) => item === currentMenuItem.value);
  const activeTab = scroller?.querySelectorAll<HTMLElement>('[data-slot="link"]')[activeIndex];
  if (!scroller || !activeTab) return;

  scroller.scrollTo({
    left: activeTab.offsetLeft - (scroller.clientWidth - activeTab.offsetWidth) / 2,
    behavior
  });
}

onMounted(() => centerActiveTab('instant'));
watch(
  () => currentMenuItem.value?.path,
  () => nextTick(() => centerActiveTab('smooth'))
);

const breadcrumbs = computed<BreadcrumbItem[]>(() => {
  const menuItem = currentMenuItem.value;
  const breadcrumbs: BreadcrumbItem[] = [
    { label: 'Accueil', to: ROUTES.home },
    { label: 'Profil', to: ROUTES.profileIndex }
  ];

  if (menuItem && menuItem.path !== ROUTES.profileIndex) {
    breadcrumbs.push({ label: menuItem.label, to: menuItem.path });

    if (route.path !== menuItem.path && breadcrumbLabel.value) {
      breadcrumbs.push({ label: breadcrumbLabel.value, to: route.path });
    }
  }

  return breadcrumbs;
});
</script>

<template>
  <template v-if="currentUser">
    <section
      class="app-container bg-brand-gradient mt-16 flex h-55 flex-col justify-between gap-8 py-6!"
    >
      <p class="subtext">Votre espace Fandex</p>

      <div class="flex items-center gap-5 sm:gap-6">
        <UAvatar
          :src="currentUser.avatar ?? undefined"
          :alt="userFullname"
          :text="nameInitials(userFullname)"
          class="shrink-0"
          :ui="{
            root: 'text-4xl size-20'
          }"
        />

        <div>
          <h2 class="mb-2 text-[clamp(1.65rem,4vw,2rem)] leading-[1.1] font-bold">
            {{ userFullname }}
          </h2>
          <p class="mb-1 text-sm text-gray-300">{{ currentUser.email }}</p>
          <p class="text-sm text-gray-300">
            Membre depuis le
            <NuxtTime
              :datetime="currentUser.created_at"
              locale="fr-FR"
              year="numeric"
              month="long"
              day="2-digit"
            />
          </p>
        </div>
      </div>
    </section>

    <div class="app-container pt-0! lg:flex lg:gap-8 lg:pt-8!">
      <div
        class="bg-surface border-border sticky top-[calc(4.0625rem+env(safe-area-inset-top))] z-40 mx-[calc(var(--app-container-padding)*-1)] border-b transition-[top] duration-300 lg:hidden"
        :class="{ 'max-lg:top-[env(safe-area-inset-top)]': isHeaderHidden }"
      >
        <div
          ref="tabsScroller"
          class="no-scrollbar scroll-fade overflow-x-auto px-(--app-container-padding)"
          :style="fadeStyle"
        >
          <UNavigationMenu
            :items="tabItems"
            variant="link"
            highlight
            aria-label="Espace personnel"
            :ui="{
              root: 'w-max min-w-full justify-start',
              item: 'shrink-0 py-0',
              link: 'py-3.5 after:bottom-0'
            }"
          />
        </div>
      </div>

      <section class="hidden shrink-0 lg:block">
        <nav class="lg:border-border lg:w-58 lg:rounded-xl lg:border lg:p-4 2xl:w-80">
          <span class="mb-2 block text-xs font-bold tracking-wider uppercase">
            Espace personnel
          </span>

          <ul class="flex flex-col items-start gap-2">
            <li v-for="item in menuItems" :key="item.label" class="w-full">
              <NuxtLink
                :to="item.path"
                class="flex w-full items-center gap-2 rounded-lg px-3 py-2 text-sm whitespace-nowrap"
                :class="
                  item.path === route.path
                    ? 'bg-primary-strong font-bold text-white'
                    : 'hover:bg-surface-light text-gray-300'
                "
              >
                <UIcon :name="item.icon" />
                <span>{{ item.label }}</span>
              </NuxtLink>
            </li>
          </ul>
        </nav>
      </section>

      <div class="min-w-0 grow">
        <UBreadcrumb
          :items="breadcrumbs"
          separator-icon="stash:chevron-right-duotone"
          class="mb-6 w-fit max-lg:mt-6"
        />

        <slot />
      </div>
    </div>
  </template>
</template>
