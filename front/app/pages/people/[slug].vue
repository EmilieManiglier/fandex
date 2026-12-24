<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { Person } from '~/types/work';

// The slug of the name, or the TMDB id of a person whose name has no slug (not romanized)
definePageMeta({ path: `${ROUTES.people}/:slug` });

const PER_PAGE = 48;

const route = useRoute();
const page = ref(1);
// Encoded: a decoded "%2F" would otherwise lead the request to another API path
const { data } = await useApiFetch<Person>(
  `/people/${encodeURIComponent(String(route.params.slug))}`,
  { query: { page, limit: PER_PAGE } }
);

if (!data.value) {
  throw createError({ status: 404, fatal: true });
}

// A page reached by id while the name has a slug (e.g. an old link) moves to its slug URL
if (data.value.slug && route.params.slug !== data.value.slug) {
  await navigateTo(`${ROUTES.people}/${data.value.slug}`, { redirectCode: 301, replace: true });
}

const person = computed(() => data.value!);
const worksCount = computed(() => person.value.meta.count);
const photoFailed = ref(false);

watch(page, () => window.scrollTo({ top: 0, behavior: 'smooth' }));

const requestUrl = useRequestURL();
const canonicalUrl = computed(
  () => `${requestUrl.origin}${ROUTES.people}/${person.value.slug ?? person.value.id}`
);
const description = computed(
  () => `Les films, séries et animes avec ${person.value.name} sur Fandex`
);

useSeoMeta({
  title: () => `${person.value.name} - Fandex`,
  ogTitle: () => `${person.value.name} - Fandex`,
  description,
  ogDescription: description,
  ogImage: () => person.value.photo ?? undefined,
  ogUrl: canonicalUrl
});
useHead({ link: [{ rel: 'canonical', href: canonicalUrl }] });
</script>

<template>
  <section class="app-container pt-32">
    <div class="flex items-center gap-6">
      <NuxtImg
        v-if="person.photo && !photoFailed"
        :src="person.photo"
        :alt="person.name"
        width="128"
        height="128"
        class="border-border size-24 shrink-0 rounded-full border object-cover md:size-32"
        @error="photoFailed = true"
      />
      <div
        v-else
        class="border-border bg-surface-elevated flex-center-center size-24 shrink-0 rounded-full border md:size-32"
      >
        <UIcon name="lucide:user-round" class="size-12 text-gray-400" aria-hidden="true" />
      </div>

      <div>
        <p class="text-secondary mb-2 text-sm font-bold uppercase">Filmographie</p>
        <h1 class="heading-1 font-bold text-pretty">{{ person.name }}</h1>
        <p class="mt-2 text-sm text-gray-300">
          {{ worksCount }} œuvre{{ worksCount > 1 ? 's' : '' }} dans le catalogue
        </p>
      </div>
    </div>

    <p v-if="!worksCount" class="my-12 text-gray-300">
      Les œuvres de {{ person.name }} sont masquées par vos préférences de contenu.
    </p>

    <template v-else>
      <ul
        class="my-12 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 xl:grid-cols-[repeat(auto-fill,minmax(13rem,1fr))]"
      >
        <li v-for="work in person.works" :key="work.slug" class="flex flex-col gap-2">
          <WorkCard :work="work" fluid />
          <p v-if="work.character" class="text-sm text-gray-300">
            <span class="sr-only">Rôle : </span>{{ work.character }}
          </p>
        </li>
      </ul>

      <AppPagination
        v-if="worksCount > PER_PAGE"
        v-model:page="page"
        :items-per-page="PER_PAGE"
        :total="worksCount"
        class="mb-6"
      />
    </template>
  </section>
</template>
