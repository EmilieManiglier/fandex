<script setup lang="ts">
import { type Work, type Genre, workTypes } from '~/types/work';
import WorkForm from './-components/WorkForm.vue';
import { ROUTES } from '~/constants/routeNames.js';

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

const workPath = computed(() => {
  if (!work.value?.work_type) return undefined;
  switch (work.value.work_type) {
    case workTypes.MOVIE:
      return `${ROUTES.movies}/${work.value.slug}`;
    case workTypes.SERIE:
      return `${ROUTES.series}/${work.value.slug}`;
    case workTypes.ANIME:
      return `${ROUTES.animes}/${work.value.slug}`;
    case workTypes.MANGA:
      return `${ROUTES.mangas}/${work.value.slug}`;
    default:
      return undefined;
  }
});
</script>

<template>
  <section class="mx-auto max-w-4xl p-6">
    <div class="mb-8">
      <div class="flex flex-wrap items-center justify-between gap-4">
        <NuxtLink
          to="/admin/works"
          class="text-primary mb-4 flex items-center gap-1 text-sm hover:underline"
        >
          <UIcon name="material-symbols:arrow-back" />
          Retour à la liste
        </NuxtLink>

        <NuxtLink
          :to="workPath"
          class="text-primary mb-4 flex items-center gap-1 text-sm hover:underline"
        >
          Voir la page de l'œuvre
        </NuxtLink>
      </div>
      <h1 class="text-3xl font-bold">Modifier : {{ work?.title }}</h1>
    </div>

    <div class="rounded-lg border border-(--color-border) bg-(--color-description)/5 p-6">
      <WorkForm :work="work" :genres="genres" @success="handleSuccess" />
    </div>
  </section>
</template>
