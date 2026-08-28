<script setup lang="ts">
import type { Genre } from '~/types/work';
import WorkForm from './-components/WorkForm.vue';
import { ROUTES } from '~/constants/routeNames';

type GenreWithId = Genre & { id: number };

useSeoMeta({
  title: 'Admin - Nouvelle œuvre',
  robots: 'noindex, nofollow'
});

const { data: genresData } = await useApiFetch<GenreWithId[]>('/genres');

const genres = computed(() => genresData.value ?? []);

async function handleSuccess() {
  await navigateTo(ROUTES.adminWorks);
}
</script>

<template>
  <section class="mx-auto max-w-4xl p-6">
    <div class="mb-8">
      <NuxtLink
        to="/admin/works"
        class="text-primary mb-4 flex items-center gap-1 text-sm hover:underline"
      >
        <UIcon name="material-symbols:arrow-back" />
        Retour à la liste
      </NuxtLink>
      <h1 class="text-3xl font-bold">Nouvelle œuvre</h1>
    </div>

    <div class="rounded-lg border border-(--color-border) bg-(--color-description)/5 p-6">
      <WorkForm :genres="genres" @success="handleSuccess" />
    </div>
  </section>
</template>
