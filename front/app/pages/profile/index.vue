<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { List } from '~/types/list';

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

const { favoritesList, fetchFavorites } = useFavorites();
const { data: listsData } = await useApiFetch<{ lists: List[] }>('/lists');

const lists = computed(() => listsData.value?.lists ?? []);
const favoriteWorks = computed(() => favoritesList.value?.works?.slice(0, 4) ?? []);
const previewLists = computed(() => lists.value.filter((list) => !list.is_auto_list).slice(0, 3));

const menuItems = [
  { label: 'Mon profil', icon: 'lucide:user-round', path: ROUTES.profileIndex },
  { label: 'Mes favoris', icon: 'lucide:heart', path: ROUTES.profileFavorites },
  { label: 'Mes listes', icon: 'lucide:book-marked', path: ROUTES.profileLists },
  { label: 'Mes informations', icon: 'lucide:settings', path: ROUTES.profileSettings }
];

onMounted(() => {
  if (currentUser.value) fetchFavorites();
});
</script>

<template>
  <template v-if="currentUser">
    <section
      class="app-container mt-22 flex h-55 flex-col justify-between gap-8 bg-[linear-gradient(105deg,#1a1d36_0%,#29234e_52%,#0b3535_100%)] py-6!"
    >
      <h1 class="subtext">Votre espace Fandex</h1>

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
          <p class="mb-1 text-xs text-gray-300">{{ currentUser.email }}</p>
          <p class="text-xs text-gray-300">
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
        <section class="max-lg:p-4 lg:mb-12">
          <div class="mb-5 flex items-center justify-between gap-4">
            <h2 class="title-lg">Mes favoris</h2>
            <UButton
              variant="link"
              trailing-icon="lucide:arrow-right"
              :to="ROUTES.profileFavorites"
            >
              Voir tout
            </UButton>
          </div>

          <div v-if="favoriteWorks.length" class="flex flex-wrap gap-4 lg:gap-6">
            <WorkCard
              v-for="work in favoriteWorks"
              :key="work.slug"
              :work="work"
              class="h-50 w-35 md:h-64 md:w-48 lg:h-80 lg:w-52"
            />
          </div>
          <p v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
            Ajoutez des œuvres à vos favoris pour les retrouver ici.
          </p>
        </section>

        <section class="max-lg:p-4">
          <div class="mb-5 flex items-center justify-between gap-4">
            <h2 class="title-lg">Mes listes</h2>
            <UButton variant="link" trailing-icon="lucide:arrow-right" :to="ROUTES.profileLists">
              Gérer mes listes
            </UButton>
          </div>

          <div v-if="previewLists.length" class="grid grid-cols-1 gap-6 sm:grid-cols-3">
            <NuxtLink
              v-for="list in previewLists"
              :key="list.slug"
              :to="`${ROUTES.profileLists}/${list.slug}`"
              class="group hover:border-primary-400 border-border bg-surface-elevated overflow-hidden rounded-xl border transition duration-200 hover:-translate-y-0.5"
            >
              <div
                v-if="list.works && list.works.length >= 3"
                class="bg-surface-light grid h-32 grid-cols-3"
              >
                <NuxtImg
                  v-for="work in list.works.slice(0, 3)"
                  :key="work.slug"
                  :src="work.poster ?? undefined"
                  :alt="work.title"
                  width="160"
                  height="220"
                  class="h-full w-full object-cover"
                />
              </div>
              <div v-else class="bg-surface-light grid h-32 place-items-center text-gray-400">
                <UIcon name="lucide:book-marked" class="h-8 w-8" />
              </div>
              <h3 class="mt-3 px-3.5 font-bold">{{ list.name }}</h3>
              <p class="text-secondary-400 px-3.5 pb-3.5 text-xs">
                {{ list.works_count }} œuvre{{ list.works_count > 1 ? 's' : '' }}
              </p>
            </NuxtLink>
          </div>
          <p v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
            Créez votre première liste pour organiser vos œuvres.
          </p>
        </section>
      </div>
    </div>
  </template>
</template>
