<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import type { Franchise } from '~/types/franchise';
import FranchiseForm from './-components/FranchiseForm.vue';
import { ROUTES } from '~/constants/routeNames';

const route = useRoute();
const slug = computed(() => route.params.slug as string);
const { data: franchiseData, error: franchiseError } = await useApiFetch<Franchise>(
  `/franchises/${slug.value}`
);

if (franchiseError.value || !franchiseData.value) {
  throw createError({ status: 404, fatal: true, message: 'Franchise non trouvée' });
}

useSeoMeta({
  title: 'Admin - Modifier la franchise',
  robots: 'noindex, nofollow'
});

const franchise = computed(() => franchiseData.value);
const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les franchises', to: ROUTES.adminFranchises },
  { label: 'Modifier la franchise' }
]);

async function handleSuccess(updatedFranchise: Franchise) {
  if (updatedFranchise.slug !== slug.value) {
    await navigateTo(`${ROUTES.adminFranchises}/${updatedFranchise.slug}`);
  }
}
</script>

<template>
  <section class="app-container pt-32 lg:mx-auto lg:max-w-7xl">
    <UBreadcrumb :items="breadcrumbs" separator-icon="stash:chevron-right-duotone" class="mb-12" />
    <h1 class="mb-8 text-3xl font-bold">Modifier : {{ franchise?.name }}</h1>

    <FranchiseForm :franchise="franchise" @success="handleSuccess" />
  </section>
</template>
