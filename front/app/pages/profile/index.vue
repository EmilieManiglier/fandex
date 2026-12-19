<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import { FAVORITES_SLUG, type List } from '~/types/list';
import type { PaginatedWorks } from '~/types/work';
import ListItem from './-components/ListItem.vue';

definePageMeta({ path: '/profil', layout: 'profile-layout' });

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

if (!currentUser.value) {
  throw createError({ status: 404, fatal: true });
}

const { favoritesList } = useFavorites();
// The latest favorites only: the list itself just holds the favorite slugs
const [{ data: listsData }, { data: latestFavorites, refresh: refreshLatestFavorites }] =
  await Promise.all([
    useApiFetch<{ lists: List[] }>('/lists'),
    useApiFetch<PaginatedWorks>('/works', { query: { list: FAVORITES_SLUG, limit: 4 } })
  ]);

// A work removed from the favorites with the heart of its card leaves the preview
watch(
  () => favoritesList.value?.works_count,
  (count, previousCount) => {
    if (previousCount !== undefined && count !== previousCount) refreshLatestFavorites();
  }
);

const lists = computed(() => listsData.value?.lists ?? []);
const favoriteWorks = computed(() => latestFavorites.value?.works ?? []);
const previewLists = computed(() => lists.value.slice(0, 3));
</script>

<template>
  <section class="max-lg:py-4 lg:mb-12">
    <div class="mb-5 flex items-center justify-between gap-4">
      <h2 class="heading-3 font-bold">Mes favoris</h2>
      <UButton
        v-if="favoriteWorks.length"
        variant="link"
        trailing-icon="lucide:arrow-right"
        :to="ROUTES.profileFavorites"
      >
        Tous mes favoris
      </UButton>
    </div>

    <div
      v-if="favoriteWorks.length"
      class="grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4"
    >
      <WorkCard v-for="work in favoriteWorks" :key="work.slug" :work="work" />
    </div>
    <div v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      <p>Ajoutez des œuvres à vos favoris pour les retrouver ici.</p>
      <UButton class="mt-4" :to="ROUTES.catalogue" trailing-icon="lucide:arrow-right">
        Voir le catalogue
      </UButton>
    </div>
  </section>

  <section class="max-lg:py-4">
    <div class="mb-5 flex items-center justify-between gap-4">
      <h2 class="heading-3 font-bold">Mes listes</h2>
      <UButton variant="link" trailing-icon="lucide:arrow-right" :to="ROUTES.profileLists">
        Toutes mes listes
      </UButton>
    </div>

    <div v-if="lists.length" class="grid grid-cols-1 gap-6 sm:grid-cols-3">
      <ListItem v-for="list in previewLists" :key="list.slug" :list="list" />
    </div>
    <p v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      Créez votre première liste pour organiser vos œuvres.
    </p>
  </section>
</template>
