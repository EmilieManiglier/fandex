<script setup lang="ts">
import type { WorkFacets } from '~/types/catalogue';
import { workTypeLabelPlurals, type PaginatedWorks, type WorkType } from '~/types/work';
import ActiveFilterChips from './-components/ActiveFilterChips.vue';
import CatalogueToolbar from './-components/CatalogueToolbar.vue';

const props = defineProps<{ workType?: WorkType; onSearchPage?: boolean }>();

useSeoMeta({
  title: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  ogTitle: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  description:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.',
  ogDescription:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.'
});

const route = useRoute();
const router = useRouter();
const { $viewport } = useNuxtApp();
const isMobile = computed(() => $viewport.isLessThan('tablet'));

const {
  search,
  workType,
  availableFilters,
  filters,
  setFilter,
  setWorkType,
  removeSearch,
  apiQuery
} = useCatalogueFilters();
const { optionLabel } = useCatalogueFilterOptions();

const currentPage = computed({
  get: () => Number(route.query.page) || 1,
  set: async (value) => {
    await router.push({ query: { ...route.query, page: value > 1 ? value : undefined } });
    // Nuxt keeps the scroll position when only the query changes: go back to the top of the list
    window.scrollTo({ top: 0 });
  }
});

const worksQuery = computed(() => ({ ...apiQuery(), page: currentPage.value }));
const facetsQuery = computed(() => apiQuery());

const [{ data: worksData }, { data: facets }] = await Promise.all([
  useApiFetch<PaginatedWorks>('/works', { query: worksQuery }),
  useApiFetch<WorkFacets>('/works/facets', { query: facetsQuery })
]);

// When nothing matches, the API tells which filter brings back the most works once removed
const blockingFilter = computed(() => {
  const blocking = facets.value?.blocking_filter;
  if (!blocking) return null;

  const count = `${formatExactCount(blocking.count)} œuvre${blocking.count > 1 ? 's' : ''}`;

  if (blocking.filter === 'search') {
    return { label: `Retirer la recherche « ${search.value} »`, count, remove: removeSearch };
  }
  if (blocking.filter === 'work_type' && workType.value) {
    return {
      label: `Voir tous les types, pas seulement les ${workTypeLabelPlurals[workType.value].toLowerCase()}`,
      count,
      remove: () => setWorkType(null)
    };
  }

  const filter = availableFilters.value.find((item) => item.key === blocking.filter);
  if (!filter) return null;

  const summary = summarizeFilterValue(filter, filters.value[filter.key]!, (value) =>
    optionLabel(filter, value)
  );
  return {
    label: `Retirer le filtre ${filter.label}${summary ? ` (${summary})` : ''}`,
    count,
    remove: () => setFilter(filter.key, emptyFilterValue(filter))
  };
});
</script>

<template>
  <section class="xs:px-12 mx-auto max-w-7xl p-6 pt-32">
    <p class="text-secondary mb-3 text-sm font-bold text-pretty uppercase">
      Explorez votre univers
    </p>
    <div class="flex flex-col items-baseline justify-between gap-4 sm:flex-row">
      <h1 class="heading-1 font-bold">Toutes les œuvres</h1>

      <p class="text-sm text-gray-300">
        {{ worksData?.meta?.count ? formatExactCount(worksData.meta.count) : 'Aucun' }}
        résultat{{ worksData?.meta?.count && worksData?.meta?.count > 1 ? 's' : '' }}
      </p>
    </div>

    <CatalogueToolbar :facets="facets" class="mt-8" />
    <div class="mt-3 lg:hidden">
      <ActiveFilterChips />
    </div>

    <div
      v-if="worksData && worksData.works.length === 0"
      class="mt-12 flex flex-col items-center gap-4 text-center"
      role="status"
    >
      <p class="text-gray-300">Aucune œuvre ne correspond à ces filtres.</p>
      <UButton
        v-if="blockingFilter"
        color="primary"
        variant="outline"
        @click="blockingFilter.remove"
      >
        {{ blockingFilter.label }}
        <span class="font-normal text-gray-300">· {{ blockingFilter.count }}</span>
      </UButton>
    </div>

    <div
      v-else-if="worksData"
      class="my-12 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 lg:grid-cols-5"
    >
      <TransitionGroup name="work-list" tag="div" class="contents">
        <WorkCard v-for="work in worksData.works" :key="work.slug" :work="work" />
      </TransitionGroup>
    </div>

    <UPagination
      v-if="worksData && worksData.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="20"
      :total="worksData.meta.count"
      :sibling-count="isMobile ? 1 : 2"
      :show-edges="!isMobile"
      class="flex-center-center mb-6"
    />
  </section>
</template>

<style scoped>
.work-list-enter-active {
  transition: all 0.3s ease;
}

.work-list-enter-from {
  opacity: 0;
  transform: translateY(20px) scale(0.95);
}

.work-list-enter-to {
  opacity: 1;
  transform: translateY(0) scale(1);
}

.work-list-move {
  transition: none;
}
</style>
