<script setup lang="ts">
import { isWorkType, type Genre, type PaginatedWorks } from '~/types/work';
import type { Franchise, PaginatedFranchises } from '~/types/franchise';
import WorkForm from './-components/WorkForm.vue';
import { ROUTES } from '~/constants/routeNames';
import type { BreadcrumbItem } from '@nuxt/ui';

type GenreWithId = Genre & { id: number };

useSeoMeta({
  title: 'Admin - Nouvelle œuvre',
  robots: 'noindex, nofollow'
});

const [{ data: genresData }, { data: franchisesData }, { data: worksData }] = await Promise.all([
  useApiFetch<GenreWithId[]>('/genres'),
  useApiFetch<PaginatedFranchises>('/franchises', { query: { limit: 1000 } }),
  useApiFetch<PaginatedWorks>('/works', { query: { limit: 1000, all_content: true } })
]);

const route = useRoute();
// Prefilled from a search without result
const initialSearch = computed(() =>
  typeof route.query.search === 'string' ? route.query.search.trim() : ''
);
const initialWorkType = computed(() =>
  isWorkType(route.query.work_type) ? route.query.work_type : undefined
);

const genres = computed(() => genresData.value ?? []);
const franchises = computed<Franchise[]>(() => franchisesData.value?.franchises ?? []);
const works = computed(() => worksData.value?.works ?? []);
const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les œuvres', to: ROUTES.adminWorks },
  { label: 'Nouvelle œuvre' }
]);

async function handleSuccess() {
  await navigateTo(ROUTES.adminWorks);
}
</script>

<template>
  <section class="app-container pt-32">
    <div class="mb-8">
      <UBreadcrumb
        :items="breadcrumbs"
        separator-icon="stash:chevron-right-duotone"
        class="mb-12"
      />
      <h1 class="text-3xl font-bold">Nouvelle œuvre</h1>
    </div>

    <WorkForm
      :genres="genres"
      :franchises="franchises"
      :works="works"
      :initial-search="initialSearch"
      :initial-work-type="initialWorkType"
      @success="handleSuccess"
    />
  </section>
</template>
