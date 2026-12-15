<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { List } from '~/types/list';

const props = defineProps<{
  list: List;
}>();

const emit = defineEmits<{
  deleted: [];
}>();

async function handleDeleteList() {
  const response = await useApiFetch(`/lists/${props.list.slug}`, { method: 'DELETE' });

  if (response.status.value === 'success') {
    emit('deleted');

    toast.success('Liste supprimée');
  } else {
    toast.error('Erreur lors de la suppression de la liste');
  }
}
</script>

<template>
  <ConfirmModal
    title="Supprimer cette liste ?"
    description="Cette action est irréversible. Les œuvres qu'elle contient ne seront pas supprimées."
    confirm-label="Supprimer"
    @confirm="handleDeleteList"
  >
    <UButton
      icon="material-symbols:delete-outline-rounded"
      variant="outline"
      class="flex-center-center text-error h-8 w-8 rounded-lg!"
      color="neutral"
    >
      <span class="sr-only">Supprimer la liste {{ list.name }}</span>
    </UButton>
  </ConfirmModal>
</template>
