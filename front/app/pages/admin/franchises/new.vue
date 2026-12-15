<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import type { FranchiseDetails } from '~/types/franchise';
import FranchiseForm from './-components/FranchiseForm.vue';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Admin - Nouvelle franchise',
  robots: 'noindex, nofollow'
});

const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les franchises', to: ROUTES.adminFranchises },
  { label: 'Nouvelle franchise' }
]);

async function handleSuccess(franchise: FranchiseDetails) {
  await navigateTo(`${ROUTES.adminFranchises}/${franchise.slug}`);
}
</script>

<template>
  <section class="app-container pt-32 lg:mx-auto lg:max-w-7xl">
    <UBreadcrumb :items="breadcrumbs" separator-icon="stash:chevron-right-duotone" class="mb-12" />
    <h1 class="mb-8 text-3xl font-bold">Nouvelle franchise</h1>

    <FranchiseForm @success="handleSuccess" />
  </section>
</template>
