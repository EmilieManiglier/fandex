<script setup lang="ts">
import type { BreadcrumbItem } from '@nuxt/ui';
import type { FranchiseDetails } from '~/types/franchise';
import FranchiseForm from './-components/FranchiseForm.vue';
import FranchiseWorks from './-components/FranchiseWorks.vue';
import FranchiseMerge from './-components/FranchiseMerge.vue';
import { ROUTES } from '~/constants/routeNames';

const route = useRoute();
const slug = computed(() => route.params.slug as string);
const { data: franchiseData, error: franchiseError } = await useApiFetch<FranchiseDetails>(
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
const formFranchise = ref<FranchiseDetails | null>(franchiseData.value);
const tmdbCollectionIds = computed(
  () =>
    franchise.value?.external_ids
      .filter((externalId) => externalId.source === 'tmdb')
      .map((externalId) => externalId.external_id) ?? []
);
const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les franchises', to: ROUTES.adminFranchises },
  { label: 'Modifier la franchise' }
]);

async function handleSuccess(updatedFranchise: FranchiseDetails) {
  if (updatedFranchise.slug !== slug.value) {
    await navigateTo(`${ROUTES.adminFranchises}/${updatedFranchise.slug}`);
    return;
  }

  franchiseData.value = updatedFranchise;
  formFranchise.value = updatedFranchise;
}

function handleWorksUpdate(updatedFranchise: FranchiseDetails) {
  franchiseData.value = updatedFranchise;
}

// A merge can fill the blank description and images with the ones of the merged franchise
function handleMerge(updatedFranchise: FranchiseDetails) {
  franchiseData.value = updatedFranchise;
  formFranchise.value = updatedFranchise;
}
</script>

<template>
  <section class="app-container pt-32 lg:mx-auto lg:max-w-7xl">
    <UBreadcrumb :items="breadcrumbs" separator-icon="stash:chevron-right-duotone" class="mb-12" />
    <h1 class="mb-2 text-3xl font-bold">Modifier : {{ franchise?.name }}</h1>
    <p v-if="tmdbCollectionIds.length" class="subtext mb-8">
      Collection{{ tmdbCollectionIds.length > 1 ? 's' : '' }} TMDB :
      <template v-for="(collectionId, index) in tmdbCollectionIds" :key="collectionId">
        <a
          :href="`https://www.themoviedb.org/collection/${collectionId}`"
          target="_blank"
          rel="noopener noreferrer"
          class="underline"
          >{{ collectionId }}</a
        ><span v-if="index < tmdbCollectionIds.length - 1">, </span>
      </template>
    </p>
    <div v-else class="mb-8" />

    <div class="space-y-8">
      <FranchiseForm :franchise="formFranchise" @success="handleSuccess" />

      <template v-if="franchise">
        <FranchiseWorks :franchise="franchise" @update="handleWorksUpdate" />
        <FranchiseMerge :franchise="franchise" @update="handleMerge" />
      </template>
    </div>
  </section>
</template>
