<script setup lang="ts">
import type { List } from '~/types/list';
import ListForm from './-components/ListForm.vue';
import DeleteListModal from './-components/DeleteListModal.vue';
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.profileLists, layout: 'profile-layout' });

const { data, refresh } = await useApiFetch<{ lists: List[] }>('/lists');
const listModalOpen = ref(false);
const localLists = ref<List[]>([]);
const listToEdit = ref<List | null>(null);

watch(
  () => data.value?.lists,
  (nextLists) => {
    localLists.value = nextLists ?? [];
  },
  { immediate: true }
);

const lists = computed(() => localLists.value);

function handleListCreated(newList: List) {
  localLists.value = [newList, ...localLists.value];
  listModalOpen.value = false;
}

function handleListUpdated(updatedList: List) {
  localLists.value = localLists.value.map((list) =>
    list.slug === updatedList.slug ? updatedList : list
  );
  listModalOpen.value = false;
  listToEdit.value = null;
}

function handleOpenCreateListModal() {
  listToEdit.value = null;
  listModalOpen.value = true;
}

function handleEditList(list: List) {
  listToEdit.value = list;
  listModalOpen.value = true;
}

async function handleListDeleted() {
  await refresh();
}
</script>

<template>
  <div class="flex items-center justify-between gap-4 mt-10 mb-6">
    <h2 class="title-lg">Mes listes</h2>
    <UModal v-model:open="listModalOpen">
      <UButton icon="mdi:playlist-plus" @click="handleOpenCreateListModal">Créer une liste</UButton>

      <template #content>
        <ListForm
          :list-to-edit="listToEdit"
          @created="handleListCreated"
          @updated="handleListUpdated"
        />
      </template>
    </UModal>
  </div>

  <p v-if="lists.length === 0" class="text-description">Vous n'avez pas encore créé de liste.</p>

  <div v-else class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
    <article
      v-for="list in lists"
      :key="list.slug"
      class="rounded-lg border border-(--color-border) bg-(--color-description)/30 p-4 flex flex-col justify-between"
    >
      <div class="flex items-start justify-between gap-4">
        <div>
          <h3 class="title-sm">{{ list.name }}</h3>
          <p class="text-(--color-description) text-sm">
            {{ list.description ?? '' }}
          </p>
        </div>

        <div class="flex items-center gap-2">
          <UButton
            icon="ic:outline-mode-edit"
            variant="outline"
            class="rounded-lg! h-8 w-8 flex-center-center"
            color="neutral"
            @click="handleEditList(list)"
          >
            <span class="sr-only">Éditer la liste {{ list.name }}</span>
          </UButton>

          <DeleteListModal :list="list" @deleted="handleListDeleted" />
        </div>
      </div>

      <div class="flex items-center justify-between mt-4">
        <p class="text-sm text-(--color-description)">{{ list.works_count }} oeuvres</p>
        <p class="text-xs text-(--color-description) flex items-center gap-2">
          <UIcon :name="list.is_public ? 'mdi:earth' : 'mdi:lock'" class="w-4 h-4" />
          {{ list.is_public ? 'Publique' : 'Privée' }}
        </p>
      </div>
    </article>
  </div>
</template>
