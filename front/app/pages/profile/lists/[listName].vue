<script setup lang="ts">
import AddWorkToListModal from '../-components/AddWorkToListModal.vue';
import { ROUTES } from '~/constants/routeNames';
import type { List } from '~/types/list';
import type { Work } from '~/types/work';

definePageMeta({ path: `${ROUTES.profileLists}/:listName`, layout: 'profile-layout' });

const route = useRoute();
const { removeWorkFromList } = useWorkList();

const routeListName = String(route.params.listName || '');

const { data: list, refresh: refreshList } = await useApiFetch<List>(
  `/lists/${route.params.listName}`
);

const listName = computed(() => list.value?.name || routeListName);

const listWorks = computed(() => list.value?.works ?? []);
const listWorkSlugs = computed(() => new Set(listWorks.value.map((work) => work.slug)));

async function handleWorkAdded() {
  await refreshList();
}

async function handleRemoveWork(work: Work) {
  if (!list.value || !work?.slug) return;

  await removeWorkFromList(list.value, work.slug);
  await refreshList();
}
</script>

<template>
  <NuxtLink :to="ROUTES.profileLists" class="flex-center-center mt-10 mb-6 w-fit">
    <UIcon name="mdi:arrow-left" class="mr-2" />
    Mes listes
  </NuxtLink>

  <div v-if="list" class="mb-6 flex flex-col justify-between gap-4 md:flex-row md:items-center">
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
      :list="list"
      :existing-work-slugs="Array.from(listWorkSlugs)"
      @added="handleWorkAdded"
    />
  </div>

  <div
    v-if="list && listWorks.length === 0"
    class="flex-center-center flex-col rounded-lg border border-dashed border-(--color-border) p-4"
  >
    <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

    <p class="mb-2 text-lg font-bold text-(--color-text-secondary)">Cette liste est vide.</p>
    <p class="mb-8 text-sm text-(--color-description)">
      Ajoutez votre première œuvre pour commencer à la remplir.
    </p>

    <AddWorkToListModal
      :list="list"
      :existing-work-slugs="Array.from(listWorkSlugs)"
      @added="handleWorkAdded"
    />
  </div>

  <div
    v-else-if="list && listWorks.length > 0"
    class="grid max-w-5xl grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-5"
  >
    <WorkCard v-for="work in listWorks" :key="work.slug" :work="work">
      <template #action-top>
        <button
          type="button"
          class="text-error flex-center-center bg-error/40 absolute top-2 left-2 h-9 w-9 shrink-0 rounded-full opacity-0 transition-colors group-hover:z-50 group-hover:opacity-100 hover:bg-white"
          @click="handleRemoveWork(work)"
        >
          <UIcon name="material-symbols:delete-outline-rounded" />
          <span class="sr-only">Supprimer de la liste</span>
        </button>
      </template>
    </WorkCard>
  </div>
</template>
