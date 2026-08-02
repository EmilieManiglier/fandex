<script setup lang="ts">
import type { List } from '~/types/list';

const props = defineProps<{
  list: List;
}>();

const emit = defineEmits<{
  deleted: [];
}>();

const toast = useToast();

const deleteModalOpen = ref(false);

async function handleDeleteList(list: List) {
  deleteModalOpen.value = false;

  const response = await useApiFetch(`/lists/${list.slug}`, { method: 'DELETE' });

  if (response.status.value === 'success') {
    emit('deleted');

    toast.add({
      title: 'Liste supprimée',
      color: 'success'
    });
  } else {
    toast.add({
      title: 'Erreur lors de la suppression de la liste',
      color: 'error'
    });
  }
}
</script>

<template>
  <UModal v-model:open="deleteModalOpen">
    <UButton
      icon="material-symbols:delete-outline-rounded"
      variant="outline"
      class="flex-center-center text-error h-8 w-8 rounded-lg!"
      color="neutral"
    >
      <span class="sr-only">Supprimer la liste {{ list.name }}</span>
    </UButton>

    <template #content>
      <div class="p-6">
        <p class="title-md mb-6 font-bold">Supprimer cette liste ?</p>

        <p>Cette action est irréversible. Les œuvres qu'elle contient ne seront pas supprimées.</p>

        <div class="mt-6 flex items-center gap-4">
          <UButton
            variant="outline"
            color="neutral"
            class="btn-secondary h-fit py-2!"
            @click="deleteModalOpen = false"
          >
            Annuler
          </UButton>

          <UButton
            variant="outline"
            color="error"
            class="btn-error h-fit py-2!"
            @click="handleDeleteList(list)"
          >
            Supprimer
          </UButton>
        </div>
      </div>
    </template>
  </UModal>
</template>
