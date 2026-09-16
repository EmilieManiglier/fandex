<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: '/profil' });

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

if (!currentUser.value) {
  throw createError({ status: 404, fatal: true });
}

const menuItems = [
  { label: 'Mon profil', icon: 'lucide:user-round', path: ROUTES.profileIndex },
  { label: 'Mes favoris', icon: 'lucide:heart', path: ROUTES.profileFavorites },
  { label: 'Mes listes', icon: 'lucide:book-marked', path: ROUTES.profileLists },
  { label: 'Mes informations', icon: 'lucide:settings', path: ROUTES.profileSettings }
];
</script>

<template>
  <template v-if="currentUser">
    <section
      class="app-container mt-22 flex h-55 flex-col justify-between gap-8 bg-[linear-gradient(105deg,#1a1d36_0%,#29234e_52%,#0b3535_100%)] py-6!"
    >
      <p class="subtext">Votre espace Fandex</p>

      <div class="flex items-center gap-5 sm:gap-6">
        <UAvatar
          :src="currentUser.avatar ?? undefined"
          :alt="userFullname"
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

    <div class="lg:flex">
      <section class="max-lg:bg-surface-light shrink-0 px-4 py-6 lg:pr-0 lg:pl-8">
        <nav class="lg:border-border lg:w-58 lg:rounded-xl lg:border lg:p-4">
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
                    ? 'bg-primary/60 font-bold text-white'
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

      <div class="grow lg:p-6 xl:px-12 2xl:max-w-7xl">
        <slot />
      </div>
    </div>
  </template>
</template>
