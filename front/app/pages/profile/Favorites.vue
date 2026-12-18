<script setup lang="ts">
import ActiveFilterChips from '~/components/catalogue/ActiveFilterChips.vue';
import CatalogueToolbar from '~/components/catalogue/CatalogueToolbar.vue';
import NoMatchingWorks from '~/components/catalogue/NoMatchingWorks.vue';
import { ROUTES } from '~/constants/routeNames';
import { FAVORITES_SLUG, type List } from '~/types/list';

definePageMeta({ path: '/profil/mes-favoris', layout: 'profile-layout' });

const { $viewport } = useNuxtApp();
const isMobile = computed(() => $viewport.isLessThan('tablet'));

const { favoritesList } = useFavorites();

// The catalogue filters apply to the favorites
const scope = { listSlug: FAVORITES_SLUG };
provideCatalogueScope(scope);
const { currentPage, worksData, facets, blockingFilter, refresh, ready } = useCatalogueWorks(scope);

// Unfiltered number of favorites, known from the server rendering (the shared favorites load on the client)
const [{ data: favorites, refresh: refreshFavorites }] = await Promise.all([
  useApiFetch<List>(`/lists/${FAVORITES_SLUG}`, { query: { view: 'with_work_slugs' } }),
  ready
]);
const favoritesCount = computed(() => favorites.value?.works_count ?? 0);

// A work removed from the favorites with the heart of its card leaves the page too
watch(
  () => favoritesList.value?.works?.length,
  (count, previousCount) => {
    if (previousCount === undefined || count === previousCount) return;
    Promise.all([refreshFavorites(), refresh()]);
  }
);
</script>

<template>
  <div class="mb-24 max-lg:p-4">
    <div class="mt-10 mb-6 flex items-center justify-between gap-4">
      <h2 class="heading-3 font-bold">Mes favoris</h2>
      <span class="text-sm text-gray-400">
        {{ favoritesCount }} favori{{ favoritesCount > 1 ? 's' : '' }}
      </span>
    </div>

    <template v-if="favoritesCount">
      <CatalogueToolbar :facets="facets" />
      <div class="mt-3 lg:hidden">
        <ActiveFilterChips />
      </div>

      <NoMatchingWorks
        v-if="worksData && worksData.works.length === 0"
        message="Aucun favori ne correspond à ces filtres."
        :blocking-filter="blockingFilter"
      />

      <div
        v-else-if="worksData"
        class="my-6 grid grid-cols-2 gap-x-4 gap-y-6 sm:grid-cols-[repeat(auto-fill,13rem)]"
      >
        <WorkCard v-for="work in worksData.works" :key="work.slug" :work="work" fluid />
      </div>

      <UPagination
        v-if="worksData?.meta && worksData.meta.count > worksData.meta.limit"
        v-model:page="currentPage"
        :items-per-page="worksData.meta.limit"
        :total="worksData.meta.count"
        :sibling-count="isMobile ? 1 : 2"
        :show-edges="!isMobile"
        class="flex-center-center mb-6"
      />
    </template>

    <div v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      <p>Ajoutez des œuvres à vos favoris pour les retrouver ici.</p>
      <UButton class="mt-4" :to="ROUTES.catalogue" trailing-icon="lucide:arrow-right">
        Voir le catalogue
      </UButton>
    </div>
  </div>
</template>
