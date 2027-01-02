<script lang="ts" setup>
import type { CommentVisibility } from '~/types/work';
import CommentVisibilityFields from './CommentVisibilityFields.vue';

// submitLabel: the label of the submit button, "Publier" / "Enregistrer" by visibility when not given
const props = defineProps<{ saving: boolean; moderated?: boolean; submitLabel?: string }>();
const emit = defineEmits<{ submit: []; cancel: [] }>();

const content = defineModel<string>('content', { required: true });
const visibility = defineModel<CommentVisibility>('visibility', { required: true });
const spoiler = defineModel<boolean>('spoiler', { required: true });

const label = computed(
  () => props.submitLabel ?? (visibility.value === 'public' ? 'Publier' : 'Enregistrer')
);
</script>

<template>
  <form
    class="border-border-strong bg-surface-elevated focus-within:border-primary overflow-hidden rounded-[14px] border transition-colors"
    @submit.prevent="emit('submit')"
  >
    <LazyFormTextEditor v-model="content" spoiler embedded />

    <div class="border-border flex flex-wrap items-center gap-x-5 gap-y-2.5 border-t px-3 py-2.5">
      <CommentVisibilityFields
        v-model:visibility="visibility"
        v-model:spoiler="spoiler"
        :moderated="moderated"
      />

      <div class="ms-auto flex gap-1">
        <UButton type="button" variant="ghost" class="h-11 px-3.5" @click="emit('cancel')">
          Annuler
        </UButton>
        <UButton type="submit" class="h-11 px-4.5" :loading="saving" :disabled="saving">
          {{ label }}
        </UButton>
      </div>
    </div>
  </form>
</template>
