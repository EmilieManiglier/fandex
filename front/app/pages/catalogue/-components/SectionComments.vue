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
  <section v-if="isAuthenticated" class="app-container my-8">
    <div class="border-border mb-6 gap-6 border-t pt-12">
      <h2 class="mb-4 flex items-center gap-2 text-xl font-bold">
        Commentaires
        <span v-if="!loading && comments && comments.length"> ({{ comments.length }}) </span>
      </h2>

      <p class="flex items-center gap-1">
        <span class="bg-secondary block h-2 w-2 shrink-0 rounded-full" />
        <span class="text-sm text-gray-400">Espace réservé aux membres connectés</span>
      </p>
    </div>

    <form @submit.prevent="handleCommentSubmit">
      <FormTextEditor v-model="comment" />

      <UTooltip
        text="Connectez-vous pour ajouter un commentaire"
        :delay-duration="0"
        :content="{
          align: 'center',
          side: 'top',
          sideOffset: 8
        }"
        :disabled="!!currentUser"
      >
        <UButton type="submit" class="my-6" :loading="isCommentSaving" :disabled="isCommentSaving">
          Publier
        </UButton>
      </UTooltip>
    </form>

    <div v-if="loading" class="text-sm text-gray-300">Chargement des commentaires...</div>

    <div v-else-if="comments.length" class="space-y-4">
      <article
        v-for="comment in comments"
        :key="comment.id"
        class="border-border bg-surface-elevated rounded-lg border p-4"
      >
        <div class="mb-6 flex items-center gap-2">
          <UAvatar
            :alt="comment.author?.username"
            :src="comment.author?.avatar ?? undefined"
            size="lg"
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
              {{ comment.author?.username }}
            </span>

            <p class="flex flex-wrap items-center gap-1 text-xs text-gray-300">
              <NuxtTime
                :datetime="comment.created_at"
                locale="fr-FR"
                year="numeric"
                month="numeric"
                day="numeric"
              />
              <!-- <template v-if="comment.updated_at !== comment.created_at"> -->
              <!-- :datetime="comment.updated_at" -->
              <template v-if="true">
                <span>· modifié le</span>
                <NuxtTime
                  :datetime="new Date()"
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
          <FormTextEditor v-model="editedContent" />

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
          class="mt-4 -ml-2 flex items-center gap-4 transition-opacity duration-300"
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
