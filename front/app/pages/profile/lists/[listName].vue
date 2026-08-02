<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import type { List } from '~/types/list';
import AddWorkToListModal from '../-components/AddWorkToListModal.vue';

definePageMeta({ path: `${ROUTES.profileLists}/:listName`, layout: 'profile-layout' });

const route = useRoute();

const { data: list, refresh: refreshList } = await useApiFetch<List>(
  `/lists/${route.params.listName}`
);

const listName = computed(() => route.params.listName as string);
const listSlug = computed(() => (route.params.listName as string) || list.value?.slug || '');

const listWorks = computed(() => list.value?.works ?? []);
const listWorkSlugs = computed(() => new Set(listWorks.value.map((work) => work.slug)));

async function handleWorkAdded() {
  await refreshList();
}
</script>

<template>
  <NuxtLink :to="ROUTES.profileLists" class="mt-10 flex-center-center mb-6 w-fit">
    <UIcon name="mdi:arrow-left" class="mr-2" />
    Mes listes
  </NuxtLink>

  <div v-if="list" class="flex md:items-center justify-between flex-col md:flex-row gap-4 mb-6">
    <div class="flex items-center gap-2">
      <h2 class="title-lg">
        {{ listName }}
      </h2>

      <UBadge
        :icon="list.is_public ? 'mdi:earth' : 'mdi:lock'"
        size="md"
        color="secondary"
        variant="solid"
        class="rounded-full text-white"
      >
        {{ list?.is_public ? 'Publique' : 'Privée' }}
      </UBadge>
    </div>

    <AddWorkToListModal
      :list-name="list.name"
      :list-slug="listSlug"
      :existing-work-slugs="Array.from(listWorkSlugs)"
      @added="handleWorkAdded"
    />
  </div>

  <div
    v-if="list && listWorks.length === 0"
    class="flex-center-center flex-col p-4 border border-dashed border-(--color-border) rounded-lg"
  >
    <UIcon name="lucide:library-big" class="w-9 h-9 mb-8" />

    <p class="font-bold text-lg text-(--color-text-secondary) mb-2">Cette liste est vide.</p>
    <p class="text-(--color-description) text-sm mb-8">
      Ajoutez votre première œuvre pour commencer à la remplir.
    </p>

    <AddWorkToListModal
      :list-name="list.name"
      :list-slug="listSlug"
      :existing-work-slugs="Array.from(listWorkSlugs)"
      @added="handleWorkAdded"
    />
  </div>

  <div
    v-else-if="list && listWorks.length > 0"
    class="grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-5 max-w-5xl"
  >
    <WorkCard v-for="work in listWorks" :key="work.slug" :work="work" />
  </div>
</template>
