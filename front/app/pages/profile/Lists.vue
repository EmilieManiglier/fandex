<script setup lang="ts">
import type { List } from '~/types/list';
import ListForm from './-components/ListForm.vue';
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.profileLists, layout: 'profile-layout' });

const { data } = await useApiFetch<{ lists: List[] }>('/lists');
const isCreateListModalOpen = ref(false);
const localLists = ref<List[]>([]);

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
  isCreateListModalOpen.value = false;
}
</script>

<template>
  <div class="flex items-center justify-between gap-4 mt-10 mb-6">
    <h2 class="title-lg">Mes listes</h2>
    <UModal v-model:open="isCreateListModalOpen">
      <UButton icon="mdi:playlist-plus">Créer une liste</UButton>

      <template #content>
        <ListForm @created="handleListCreated" />
      </template>
    </UModal>
  </div>

  <p v-if="lists.length === 0" class="text-description">Vous n'avez pas encore créé de liste.</p>

  <div v-else class="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
    <article
      v-for="list in lists"
      :key="list.slug"
      class="rounded-lg border border-(--color-border) bg-(--color-description)/30 p-4"
    >
      <h3 class="title-sm">{{ list.name }}</h3>
      <p v-if="list.description" class="text-(--color-description) text-sm">
        {{ list.description }}
      </p>
      <p class="text-sm text-(--color-description) mt-2 mb-4">{{ list.works_count }} oeuvres</p>
      <p class="text-xs text-(--color-description) mt-1 flex items-center gap-2">
        <UIcon :name="list.is_public ? 'mdi:earth' : 'mdi:lock'" class="w-4 h-4" />
        {{ list.is_public ? 'Publique' : 'Privée' }}
      </p>
    </article>
  </div>
</template>
