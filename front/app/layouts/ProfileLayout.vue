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
  { label: 'Mes informations', icon: 'lucide:settings', path: ROUTES.profileSettings }
];

const breadcrumbs = computed<BreadcrumbItem[]>(() => {
  const currentMenuItem = menuItems.find(
    (item) =>
      route.path === item.path ||
      (item.path !== ROUTES.profileIndex && route.path.startsWith(`${item.path}/`))
  );

  const breadcrumbs: BreadcrumbItem[] = [
    { label: 'Accueil', to: ROUTES.home },
    { label: 'Profil', to: ROUTES.profileIndex }
  ];

  if (currentMenuItem && currentMenuItem.path !== ROUTES.profileIndex) {
    breadcrumbs.push({ label: currentMenuItem.label, to: currentMenuItem.path });

    if (route.path !== currentMenuItem.path && breadcrumbLabel.value) {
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
      <section
        class="max-lg:bg-surface-light shrink-0 max-lg:mx-[calc(var(--app-container-padding)*-1)] max-lg:px-(--app-container-padding) max-lg:py-6"
      >
        <nav class="lg:border-border lg:w-58 lg:rounded-xl lg:border lg:p-4 2xl:w-80">
          <span class="mb-2 hidden text-xs font-bold tracking-wider uppercase lg:block">
            Espace personnel
          </span>

          <ul
            class="no-scrollbar flex items-center gap-2 max-lg:overflow-auto lg:flex-col lg:items-start"
          >
            <li v-for="item in menuItems" :key="item.label" class="lg:w-full">
              <NuxtLink
                :to="item.path"
                class="max-lg:border-border flex w-fit items-center gap-2 rounded-full px-3 py-2 text-sm whitespace-nowrap max-lg:border lg:w-full lg:rounded-lg lg:text-sm"
                :class="
                  item.path === route.path
                    ? 'bg-primary-strong font-bold text-white'
                    : 'bg-surface-elevated hover:lg:bg-surface-light text-gray-300 lg:bg-transparent'
                "
              >
                <UIcon :name="item.icon" class="hidden lg:block" />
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
