<script setup lang="ts">
import { type Work, type Genre, type PaginatedWorks } from '~/types/work';
import type { Franchise, PaginatedFranchises } from '~/types/franchise';
import WorkForm from './-components/WorkForm.vue';
import { ROUTES } from '~/constants/routeNames.js';
import type { BreadcrumbItem } from '@nuxt/ui';

type GenreWithId = Genre & { id: number };

const route = useRoute();
const slug = computed(() => route.params.slug as string);

useSeoMeta({
  title: "Admin - Modifier l'œuvre",
  robots: 'noindex, nofollow'
});

const [
  { data: workData, error: workError },
  { data: genresData },
  { data: franchisesData },
  { data: worksData }
] = await Promise.all([
  useApiFetch<Work>(`/works/${slug.value}`),
  useApiFetch<GenreWithId[]>('/genres', { query: { view: 'admin' } }),
  useApiFetch<PaginatedFranchises>('/franchises', { query: { limit: 1000 } }),
  useApiFetch<PaginatedWorks>('/works', { query: { limit: 1000, all_content: true } })
]);

if (workError.value || !workData.value) {
  throw createError({ statusCode: 404, message: 'Œuvre non trouvée' });
}

const work = computed(() => workData.value);
const genres = computed(() => genresData.value ?? []);
const franchises = computed<Franchise[]>(() => franchisesData.value?.franchises ?? []);
const works = computed<Work[]>(() => worksData.value?.works ?? []);
const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les œuvres', to: ROUTES.adminWorks },
  { label: "Modifier l'œuvre" }
]);

async function handleSuccess(updatedWork: Work) {
  // If slug changed, redirect to new URL
  if (updatedWork.slug !== slug.value) {
    await navigateTo(`${ROUTES.adminWorks}/${updatedWork.slug}`);
  }
}
</script>

<template>
  <section class="app-container pt-32 lg:mx-auto lg:max-w-7xl">
    <div class="mb-12 flex flex-wrap items-center justify-between gap-6">
      <UBreadcrumb :items="breadcrumbs" separator-icon="stash:chevron-right-duotone" />

      <UButton v-if="work && work.slug" size="sm" :to="`${ROUTES.catalogue}/${work.slug}`">
        Voir la page de l'œuvre
      </UButton>
    </div>

    <h1 class="mb-8 text-3xl font-bold">Modifier : {{ work?.title }}</h1>

    <WorkForm
      :work="work"
      :genres="genres"
      :franchises="franchises"
      :works="works"
      @success="handleSuccess"
    />
  </section>
</template>
