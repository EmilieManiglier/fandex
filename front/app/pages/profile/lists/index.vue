<script setup lang="ts">
import type { List } from '~/types/list';
import { ROUTES } from '~/constants/routeNames';
import ListForm from '../-components/ListForm.vue';
import ListItem from '../-components/ListItem.vue';

definePageMeta({ path: ROUTES.profileLists, layout: 'profile-layout' });

const { data, refresh } = await useApiFetch<{ lists: List[] }>('/lists');
const listModalOpen = ref(false);
const localLists = ref<List[]>([]);
const listToEdit = ref<List | null>(null);
const { setListsCount } = useListsCount();

watch(
  () => data.value?.lists,
  (nextLists) => {
    localLists.value = nextLists ?? [];
    // Keeps the counter of the mobile tab bar up to date after a list creation or deletion
    setListsCount(localLists.value.length);
  },
  { immediate: true }
);

const lists = computed(() => localLists.value);

async function handleListCreated() {
  await refresh();
  listModalOpen.value = false;
}

async function handleListUpdated() {
  await refresh();
  listModalOpen.value = false;
  listToEdit.value = null;
}

function handleOpenCreateListModal() {
  listToEdit.value = null;
  listModalOpen.value = true;
}
</script>

<template>
  <div class="mb-24 max-lg:py-4">
    <div class="mt-10 mb-6 flex items-center justify-between gap-4">
      <h2 class="heading-3 font-bold">Mes listes</h2>
      <UModal v-model:open="listModalOpen">
        <UButton icon="mdi:playlist-plus" @click="handleOpenCreateListModal">
          Créer une liste
        </UButton>

        <template #content>
          <ListForm
            :list-to-edit="listToEdit"
            @created="handleListCreated"
            @updated="handleListUpdated"
            @close="listModalOpen = false"
          />
        </template>
      </UModal>
    </div>

    <div
      v-if="lists && lists.length === 0"
      class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
    >
      <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

      <p class="mb-2 text-lg font-bold text-gray-300">Vous n'avez pas encore créé de liste</p>
    </div>

    <ListItem v-for="list in lists" :key="list.slug" :list="list" full-content class="mb-8" />
  </div>
</template>
