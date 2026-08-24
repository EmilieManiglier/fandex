<!-- Modal to add a work to a list, from the work show page -->
<script setup lang="ts">
import type { List } from '~/types/list';
import type { Work } from '~/types/work';
import { ROUTES } from '~/constants/routeNames';
import ListForm from '~/pages/profile/-components/ListForm.vue';

const props = defineProps<{ work: Work }>();

const { removeWorkFromList, addWorkToList } = useWorkList();

const { data: listsData, refresh: refreshLists } = await useApiFetch<{ lists: List[] }>('/lists', {
  query: { view: 'with_work_slugs' }
});

const lists = ref<List[]>([]);
const showListForm = ref(false);

watchEffect(() => {
  const allLists = listsData.value?.lists || [];
  lists.value = [...allLists].sort((a, b) => {
    const aHasWork = a.work_slugs?.includes(props.work.slug) ? 1 : 0;
    const bHasWork = b.work_slugs?.includes(props.work.slug) ? 1 : 0;
    return bHasWork - aHasWork;
  });
});

async function handleAddWork(list: List) {
  await addWorkToList(list, props.work.slug);
  await refreshLists();
}

async function handleRemoveWork(list: List) {
  await removeWorkFromList(list, props.work.slug);
  await refreshLists();
}

async function onCreateList() {
  showListForm.value = false;
  await refreshLists();
}
</script>

<template>
  <UModal :title="`Ajouter ${work.title} à ma liste`">
    <UButton
      icon="material-symbols:add-2-rounded"
      class="btn-primary flex items-center justify-center"
    >
      Ajouter à ma liste
    </UButton>

    <template #body>
      <div v-if="!showListForm" class="mb-6 flex flex-wrap items-center justify-between gap-4">
        <p class="text-sm font-semibold">Toutes mes listes</p>
        <UButton icon="mdi:playlist-plus" @click="showListForm = true"> Nouvelle liste </UButton>
      </div>

      <div v-if="lists.length === 0 && !showListForm" class="space-y-4">
        <p>Aucune liste disponible. Créez-en une pour ajouter des œuvres.</p>
      </div>

      <ListForm v-if="showListForm" @created="onCreateList" class="p-0!" />

      <div v-else class="max-h-80 overflow-y-auto">
        <div
          v-for="list in lists"
          :key="list.slug"
          class="relative mr-2 mb-4 flex items-center justify-between gap-4 rounded-lg border border-(--color-border) p-4"
        >
          <div class="flex flex-col gap-1">
            <NuxtLink
              :to="`${ROUTES.profileLists}/${list.slug}`"
              class="font-semibold hover:underline hover:underline-offset-2"
            >
              {{ list.name }}
            </NuxtLink>
            <span class="text-sm text-(--color-description)">
              {{ list.works_count }} œuvre{{ list.works_count > 2 ? 's' : '' }}
            </span>
          </div>

          <button
            v-if="list.work_slugs?.includes(work.slug)"
            type="button"
            class="text-error bg-error/20 flex-center-center h-9 w-9 shrink-0 rounded-full"
            @click="handleRemoveWork(list)"
          >
            <UIcon name="material-symbols:delete-outline-rounded" />
            <span class="sr-only">Supprimer de la liste</span>
          </button>

          <button
            v-else
            type="button"
            :disabled="list.work_slugs?.includes(work.slug)"
            class="flex-center-center h-9 w-9 shrink-0 rounded-full bg-(--color-primary)/10 text-(--color-primary) hover:bg-(--color-primary)/50 hover:text-(--color-description)"
            @click="handleAddWork(list)"
          >
            <UIcon name="material-symbols:add-rounded" size="md" />
            <span class="sr-only">Ajouter</span>
          </button>
        </div>
      </div>
    </template>
  </UModal>
</template>
