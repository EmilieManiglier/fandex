<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import {
  COMMENT_REPORT_REASONS,
  commentReportReasonLabels,
  type CommentReportReason,
  type WorkComment
} from '~/types/work';

const MESSAGE_MAX_LENGTH = 1000;

const props = defineProps<{ comment: WorkComment | null; workSlug: string }>();
const emit = defineEmits<{ reported: [comment: WorkComment] }>();

const open = defineModel<boolean>('open', { default: false });

const apiFetch = useApiFetchRaw();

const reason = ref<CommentReportReason | undefined>();
const message = ref('');
const isSending = ref(false);

const reasonItems = COMMENT_REPORT_REASONS.map((value) => ({
  value,
  label: commentReportReasonLabels[value]
}));

watch(open, (isOpen) => {
  if (!isOpen) return;
  reason.value = undefined;
  message.value = '';
});

async function handleSubmit() {
  if (!props.comment || !reason.value || isSending.value) return;

  isSending.value = true;
  try {
    await apiFetch(`/works/${props.workSlug}/comments/${props.comment.id}/report`, {
      method: 'POST',
      body: { reason: reason.value, message: message.value.trim() || undefined }
    });

    toast.success('Merci, le commentaire a été signalé à la modération');
    emit('reported', props.comment);
    open.value = false;
  } catch (error) {
    const { statusCode } = error as { statusCode?: number };
    // Rejected when already reported, or when the comment is no longer public (made private or moderated)
    if (statusCode === 422 || statusCode === 404) {
      toast.error('Ce commentaire a déjà été signalé ou ne peut plus l’être');
      emit('reported', props.comment);
      open.value = false;
    } else {
      toast.error('Impossible de signaler le commentaire');
    }
  } finally {
    isSending.value = false;
  }
}
</script>

<template>
  <UModal v-model:open="open" :ui="{ content: 'sm:max-w-lg' }">
    <template #content>
      <form
        class="bg-surface-elevated border-border flex flex-col gap-5 rounded-lg border p-4 sm:p-6"
        @submit.prevent="handleSubmit"
      >
        <div class="flex items-center justify-between gap-4">
          <h2 class="title-md font-bold">Signaler ce commentaire</h2>
          <UButton
            color="neutral"
            variant="outline"
            icon="lucide:x"
            square
            aria-label="Fermer"
            @click="open = false"
          />
        </div>

        <p class="text-sm text-gray-300">
          Le signalement est anonyme pour l’auteur du commentaire. L’équipe de modération
          l’examinera et pourra masquer le commentaire.
        </p>

        <URadioGroup v-model="reason" legend="Motif du signalement" :items="reasonItems" />

        <UFormField
          label="Précisions (facultatif)"
          :hint="`${message.length}/${MESSAGE_MAX_LENGTH}`"
        >
          <UTextarea v-model="message" :maxlength="MESSAGE_MAX_LENGTH" :rows="3" class="w-full" />
        </UFormField>

        <div class="flex items-center gap-4">
          <UButton variant="outline" color="neutral" class="p-3" @click="open = false">
            Annuler
          </UButton>
          <UButton
            type="submit"
            color="error"
            :loading="isSending"
            :disabled="!reason || isSending"
          >
            Signaler
          </UButton>
        </div>
      </form>
    </template>
  </UModal>
</template>
