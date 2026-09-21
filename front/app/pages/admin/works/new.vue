<script setup lang="ts">
import type { Genre } from '~/types/work';
import WorkForm from './-components/WorkForm.vue';
import { ROUTES } from '~/constants/routeNames';
import type { BreadcrumbItem } from '@nuxt/ui';

type GenreWithId = Genre & { id: number };

useSeoMeta({
  title: 'Admin - Nouvelle œuvre',
  robots: 'noindex, nofollow'
});

const { data: genresData } = await useApiFetch<GenreWithId[]>('/genres');

const genres = computed(() => genresData.value ?? []);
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
  <section class="app-container pt-32 lg:mx-auto lg:max-w-7xl">
    <div class="mb-8">
      <UBreadcrumb
        :items="breadcrumbs"
        separator-icon="stash:chevron-right-duotone"
        class="mb-12"
      />
      <h1 class="text-3xl font-bold">Nouvelle œuvre</h1>
    </div>

    <WorkForm :genres="genres" @success="handleSuccess" />
  </section>
</template>
