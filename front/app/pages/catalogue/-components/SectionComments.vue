<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import type { WorkComment } from '~/types/work';

const props = defineProps<{ comments: WorkComment[]; workSlug: string; loading: boolean }>();
const emit = defineEmits<{
  (e: 'comment-added', newComment: WorkComment): void;
  (e: 'comment-deleted', deletedComment: WorkComment): void;
  (e: 'comment-updated', updatedComment: WorkComment): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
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
    toast.error('Impossible d’enregistrer le commentaire');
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
    toast.error('Impossible de modifier le commentaire');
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
    toast.error('Impossible de supprimer le commentaire');
  } finally {
    isCommentSaving.value = false;
  }
}
</script>

<template>
  <section class="app-container mb-8 pt-2">
    <div class="border-border mb-6 gap-6 border-t pt-12">
      <p class="subtext mb-1">Espace membres</p>

      <div class="mb-4 flex items-center justify-between gap-2">
        <h2 class="heading-2 font-bold">Commentaires</h2>
        <span v-if="!loading && comments && comments.length" class="text-sm text-gray-400">
          {{ comments.length }} commentaire{{ comments.length > 1 ? 's' : '' }}
        </span>
      </div>
    </div>

    <p v-if="!currentUser" class="mb-6 text-sm text-gray-300">
      Connectez-vous pour ajouter un commentaire
    </p>

    <form v-else @submit.prevent="handleCommentSubmit">
      <LazyFormTextEditor v-model="comment" />

      <UButton
        type="submit"
        class="mt-3 mb-6"
        :loading="isCommentSaving"
        :disabled="isCommentSaving"
      >
        Envoyer
      </UButton>
    </form>

    <div v-if="loading" class="text-sm text-gray-300">Chargement des commentaires...</div>

    <div
      v-else-if="!comments.length && isAuthenticated"
      class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
    >
      <UIcon name="lucide:messages-square" class="mb-8 h-9 w-9" />

      <p class="mb-2 text-lg font-bold text-gray-300">Aucun commentaire pour le moment</p>
      <p class="mb-8 text-sm text-gray-400">
        Ajoutez votre premier commentaire pour commencer la discussion.
      </p>
    </div>

    <div v-else-if="comments.length" class="space-y-4">
      <article
        v-for="comment in comments"
        :key="comment.id"
        class="border-border bg-surface-elevated relative rounded-lg border p-4"
      >
        <div class="mb-6 flex items-center gap-2">
          <UAvatar
            :alt="comment.author ? displayName(comment.author) : undefined"
            :text="comment.author ? nameInitials(displayName(comment.author)) : undefined"
            :src="comment.author?.avatar ?? undefined"
            size="lg"
            class="uppercase"
          />

          <div class="flex flex-col gap-1">
            <span
              class="font-bold"
              :class="
                comment.author && comment.author.username === currentUser?.username
                  ? 'text-primary'
                  : 'text-gray-100'
              "
            >
              {{ comment.author ? displayName(comment.author) : '' }}
            </span>

            <p class="flex flex-wrap items-center gap-1 text-xs text-gray-300">
              <NuxtTime
                :datetime="comment.created_at"
                locale="fr-FR"
                year="numeric"
                month="numeric"
                day="numeric"
              />
              <template v-if="comment.updated_at !== comment.created_at">
                <span>· modifié le</span>
                <NuxtTime
                  :datetime="comment.updated_at"
                  locale="fr-FR"
                  year="numeric"
                  month="numeric"
                  day="numeric"
                />
              </template>
            </p>
          </div>
        </div>

        <form v-if="editingCommentId === comment.id" @submit.prevent="handleEditSubmit(comment)">
          <LazyFormTextEditor v-model="editedContent" />

          <div class="mt-4 flex items-center gap-2">
            <UButton type="submit" :loading="isCommentSaving">Enregistrer</UButton>
            <UButton variant="ghost" @click="cancelEditComment">Annuler</UButton>
          </div>
        </form>

        <SanitizedHtml v-else :content="comment.content" class="text-sm leading-relaxed" />

        <div
          v-if="
            editingCommentId !== comment.id &&
            comment.author &&
            comment.author.username === currentUser?.username
          "
          class="mt-4 -ml-2 flex items-center gap-4 transition-opacity duration-300 lg:absolute lg:top-0 lg:right-0"
        >
          <UButton class="shrink-0" variant="ghost" @click="startEditComment(comment)">
            <span>Modifier</span>
          </UButton>

          <UButton
            class="shrink-0"
            color="error"
            variant="ghost"
            @click="handleDeleteComment(comment)"
          >
            <span>Supprimer</span>
          </UButton>
        </div>
      </article>
    </div>
  </section>
</template>
