<script setup lang="ts">
import type { WorkType } from '~/types/work';
import ActiveFilterChips from '~/components/catalogue/ActiveFilterChips.vue';
import CatalogueToolbar from '~/components/catalogue/CatalogueToolbar.vue';
import NoMatchingWorks from '~/components/catalogue/NoMatchingWorks.vue';

const props = defineProps<{ workType?: WorkType; onSearchPage?: boolean }>();

useSeoMeta({
  title: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  ogTitle: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  description:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.',
  ogDescription:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.'
});

const WORKS_PER_PAGE = 60;

const { currentPage, worksData, facets, blockingFilter, ready } = useCatalogueWorks(undefined, {
  limit: WORKS_PER_PAGE,
  refreshOnListSave: true
});
const { search, selectedWorkTypes } = useCatalogueFilters();
const { isAdmin, missingWorkLink } = useMissingWorkLink();
// The work form only takes one type: none is given when several are selected
const missingWorkType = computed(() =>
  selectedWorkTypes.value.length === 1 ? selectedWorkTypes.value[0] : null
);
await ready;
</script>

<template>
  <section class="app-container pt-32">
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

    <NoMatchingWorks
      v-if="worksData && worksData.works.length === 0"
      message="Aucune œuvre ne correspond à ces filtres."
      :blocking-filter="blockingFilter"
    >
      <p v-if="search" class="text-sm text-gray-300">
        Vous ne trouvez pas « {{ search }} » ?
        <NuxtLink
          :to="missingWorkLink(search, missingWorkType)"
          class="text-secondary underline underline-offset-2 hover:opacity-80"
        >
          {{ isAdmin ? 'Ajouter cette œuvre' : 'Demandez son ajout' }}
        </NuxtLink>
      </p>
    </NoMatchingWorks>

    <div
      v-else-if="worksData"
      class="my-12 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 xl:grid-cols-[repeat(auto-fill,minmax(13rem,1fr))]"
    >
      <TransitionGroup name="work-list" tag="div" class="contents">
        <WorkCard v-for="work in worksData.works" :key="work.slug" :work="work" fluid />
      </TransitionGroup>
    </div>

    <AppPagination
      v-if="worksData && worksData.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="worksData.meta.limit"
      :total="worksData.meta.count"
      class="mb-6"
    />

    <ScrollToTopButton />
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
