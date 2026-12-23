<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { Person } from '~/types/work';

definePageMeta({ path: `${ROUTES.people}/:id` });

const route = useRoute();
const { data } = await useApiFetch<Person>(`/people/${route.params.id}`);

if (!data.value) {
  throw createError({ status: 404, fatal: true });
}

const person = computed(() => data.value!);
const photoFailed = ref(false);

useSeoMeta({
  title: () => `${person.value.name} - Fandex`,
  description: () => `Les films, séries et animes avec ${person.value.name} sur Fandex`
});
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
          {{ person.works.length }} œuvre{{ person.works.length > 1 ? 's' : '' }} dans le catalogue
        </p>
      </div>
    </div>

    <p v-if="!person.works.length" class="my-12 text-gray-300">
      Les œuvres de {{ person.name }} sont masquées par vos préférences de contenu.
    </p>

    <ul
      v-else
      class="my-12 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 xl:grid-cols-[repeat(auto-fill,minmax(13rem,1fr))]"
    >
      <li v-for="work in person.works" :key="work.slug" class="flex flex-col gap-2">
        <WorkCard :work="work" fluid />
        <p v-if="work.character" class="text-sm text-gray-300">
          <span class="sr-only">Rôle : </span>{{ work.character }}
        </p>
      </li>
    </ul>
  </section>
</template>
