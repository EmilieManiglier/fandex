<script setup lang="ts">
import type { Work, Genre } from '~/types/work';
import WorkForm from './-components/WorkForm.vue';

type GenreWithId = Genre & { id: number };

const route = useRoute();
const slug = computed(() => route.params.slug as string);

useSeoMeta({
  title: "Admin - Modifier l'œuvre",
  robots: 'noindex, nofollow'
});

const [{ data: workData, error: workError }, { data: genresData }] = await Promise.all([
  useApiFetch<Work>(`/works/${slug.value}`),
  useApiFetch<GenreWithId[]>('/genres', { query: { view: 'admin' } })
]);

if (workError.value || !workData.value) {
  throw createError({ statusCode: 404, message: 'Œuvre non trouvée' });
}

const work = computed(() => workData.value);
const genres = computed(() => genresData.value ?? []);

async function handleSuccess(updatedWork: Work) {
  // If slug changed, redirect to new URL
  if (updatedWork.slug !== slug.value) {
    await navigateTo(`/admin/works/${updatedWork.slug}`);
  }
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
      <h1 class="text-3xl font-bold">Modifier : {{ work?.title }}</h1>
    </div>

    <div class="rounded-lg border border-(--color-border) bg-(--color-description)/5 p-6">
      <WorkForm :work="work" :genres="genres" @success="handleSuccess" />
    </div>
  </section>
</template>
