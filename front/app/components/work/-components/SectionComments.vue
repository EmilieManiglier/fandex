<script lang="ts" setup>
import type { WorkComment } from '~/types/work';

const props = defineProps<{ comments: WorkComment[]; workSlug: string; loading: boolean }>();
const emit = defineEmits<{
  (e: 'comment-added', newComment: WorkComment): void;
  (e: 'comment-deleted', deletedComment: WorkComment): void;
  (e: 'comment-updated', updatedComment: WorkComment): void;
}>();

const toast = useToast();
const authStore = useAuthStore();
const apiFetch = useApiFetchRaw();

const comment = ref('');
const commentFormVisible = ref(false);
const isCommentSaving = ref(false);
const editingCommentId = ref<number | null>(null);
const editedContent = ref('');

const isAuthenticated = computed(() => !!authStore.currentUser);

async function handleCommentSubmit() {
  if (!isAuthenticated.value || !props.workSlug || !comment.value.trim() || isCommentSaving.value)
    return;

  isCommentSaving.value = true;
  try {
    const savedComment = await apiFetch<WorkComment>(`/works/${props.workSlug}/comments`, {
      method: 'POST',
      body: { content: comment.value }
    });

    emit('comment-added', savedComment);
    comment.value = '';
    commentFormVisible.value = false;
  } catch {
    toast.add({ title: 'Impossible d’enregistrer le commentaire', color: 'error' });
  } finally {
    isCommentSaving.value = false;
  }
}

function startEditComment(comment: WorkComment) {
  editingCommentId.value = comment.id;
  editedContent.value = comment.content;
}

function cancelEditComment() {
  editingCommentId.value = null;
  editedContent.value = '';
}

async function handleEditSubmit(comment: WorkComment) {
  if (!isAuthenticated.value || !editedContent.value.trim() || isCommentSaving.value) return;

  isCommentSaving.value = true;
  try {
    const updatedComment = await apiFetch<WorkComment>(
      `/works/${props.workSlug}/comments/${comment.id}`,
      { method: 'PATCH', body: { content: editedContent.value } }
    );

    emit('comment-updated', updatedComment);
    cancelEditComment();
  } catch {
    toast.add({ title: 'Impossible de modifier le commentaire', color: 'error' });
  } finally {
    isCommentSaving.value = false;
  }
}

async function handleDeleteComment(comment: WorkComment) {
  if (!isAuthenticated.value || !props.workSlug || isCommentSaving.value) return;

  isCommentSaving.value = true;
  try {
    await apiFetch(`/works/${props.workSlug}/comments/${comment.id}`, {
      method: 'DELETE'
    });
    emit('comment-deleted', comment);
  } catch {
    toast.add({ title: 'Impossible de supprimer le commentaire', color: 'error' });
  } finally {
    isCommentSaving.value = false;
  }
}
</script>

<template>
  <section v-if="isAuthenticated" class="my-8">
    <div class="mb-6 flex flex-wrap items-center justify-between gap-6">
      <h2 class="flex items-center gap-2 text-xl font-bold">
        Mes commentaires
        <span v-if="!loading && comments && comments.length"> ({{ comments.length }}) </span>
      </h2>
      <UButton
        icon="lucide:pencil-line"
        @click="commentFormVisible = !commentFormVisible"
        class="mb-4"
      >
        {{ commentFormVisible ? 'Masquer le formulaire' : 'Ajouter un commentaire' }}
      </UButton>
    </div>

    <form v-show="commentFormVisible" @submit.prevent="handleCommentSubmit">
      <UFormField label="Commentaire" name="comment">
        <FormTextEditor v-model="comment" />
      </UFormField>

      <UButton type="submit" class="my-6" :loading="isCommentSaving">Enregistrer</UButton>
    </form>

    <div v-if="loading" class="text-sm text-(--color-description)">
      Chargement des commentaires...
    </div>

    <p
      v-else-if="!commentFormVisible && comments && !comments.length"
      class="text-sm text-(--color-description)"
    >
      Aucun commentaire pour le moment.
    </p>

    <div v-else-if="comments.length" class="space-y-4">
      <article
        v-for="comment in comments"
        :key="comment.id"
        class="group rounded-lg border border-(--color-border) bg-(--color-surface-700) p-4"
      >
        <div class="mb-2 flex flex-wrap items-center justify-between gap-4">
          <p class="flex flex-wrap items-center gap-1 text-xs text-(--color-description)">
            <NuxtTime
              :datetime="comment.created_at"
              locale="fr-FR"
              year="numeric"
              month="numeric"
              day="numeric"
              hour="numeric"
              minute="numeric"
            />
            <template v-if="comment.updated_at !== comment.created_at">
              <span>· modifié le</span>
              <NuxtTime
                :datetime="comment.updated_at"
                locale="fr-FR"
                year="numeric"
                month="numeric"
                day="numeric"
                hour="numeric"
                minute="numeric"
              />
            </template>
          </p>

          <div
            v-if="editingCommentId !== comment.id"
            class="flex items-center gap-4 transition-opacity duration-300 lg:opacity-0 lg:group-hover:opacity-100"
          >
            <UButton
              icon="lucide:pen"
              class="shrink-0"
              :ui="{ base: 'p-2', leadingIcon: 'w-4 h-4' }"
              @click="startEditComment(comment)"
            >
              <span class="sr-only">Modifier le commentaire</span>
            </UButton>

            <UButton
              icon="lucide:trash"
              class="shrink-0"
              color="error"
              :ui="{ base: 'p-2', leadingIcon: 'w-4 h-4' }"
              @click="handleDeleteComment(comment)"
            >
              <span class="sr-only">Supprimer le commentaire</span>
            </UButton>
          </div>
        </div>

        <form v-if="editingCommentId === comment.id" @submit.prevent="handleEditSubmit(comment)">
          <FormTextEditor v-model="editedContent" />

          <div class="mt-4 flex items-center gap-2">
            <UButton type="submit" :loading="isCommentSaving">Enregistrer</UButton>
            <UButton variant="ghost" @click="cancelEditComment">Annuler</UButton>
          </div>
        </form>

        <SanitizedHtml v-else :content="comment.content" class="text-sm leading-relaxed" />
      </article>
    </div>
  </section>
</template>
