<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import type { CommentVisibility, WorkComment } from '~/types/work';
import CommentCard from './CommentCard.vue';
import CommentVisibilityFields from './CommentVisibilityFields.vue';
import ReportCommentModal from './ReportCommentModal.vue';

const props = defineProps<{
  comments: WorkComment[];
  // Total of the comments readable by the user, the not yet loaded ones included
  count: number;
  hasMore: boolean;
  workSlug: string;
  loading: boolean;
  loadingMore: boolean;
}>();
const emit = defineEmits<{
  (e: 'comment-added', newComment: WorkComment): void;
  (e: 'comment-deleted', deletedComment: WorkComment): void;
  (e: 'comment-updated', updatedComment: WorkComment): void;
  (e: 'load-more'): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();

// A new comment stays a private note unless its author publishes it
const comment = ref('');
const visibility = ref<CommentVisibility>('private');
const spoiler = ref(false);
const isCommentSaving = ref(false);

const editingComment = ref<WorkComment | null>(null);
const editedContent = ref('');
const editedVisibility = ref<CommentVisibility>('private');
const editedSpoiler = ref(false);

const commentToDelete = ref<WorkComment | null>(null);
const isDeleteModalOpen = ref(false);

const reportedComment = ref<WorkComment | null>(null);
const isReportModalOpen = ref(false);
// Reports are not returned by the API: the ones sent during the visit are remembered here
const reportedCommentIds = ref(new Set<number>());

const isAuthenticated = computed(() => !!authStore.currentUser);

async function handleCommentSubmit() {
  if (!isAuthenticated.value || !props.workSlug || !comment.value.trim() || isCommentSaving.value)
    return;

  isCommentSaving.value = true;
  try {
    const savedComment = await apiFetch<WorkComment>(`/works/${props.workSlug}/comments`, {
      method: 'POST',
      body: { content: comment.value, visibility: visibility.value, spoiler: spoiler.value }
    });

    trackEvent('comment-posted', { visibility: visibility.value, spoiler: spoiler.value });
    emit('comment-added', savedComment);
    comment.value = '';
    visibility.value = 'private';
    spoiler.value = false;
  } catch {
    toast.error('Impossible d’enregistrer le commentaire');
  } finally {
    isCommentSaving.value = false;
  }
}

function startEditComment(comment: WorkComment) {
  editingComment.value = comment;
  editedContent.value = comment.content;
  editedVisibility.value = comment.visibility;
  editedSpoiler.value = comment.spoiler;
}

function cancelEditComment() {
  editingComment.value = null;
  editedContent.value = '';
}

async function handleEditSubmit(comment: WorkComment) {
  if (!isAuthenticated.value || !editedContent.value.trim() || isCommentSaving.value) return;

  isCommentSaving.value = true;
  try {
    const updatedComment = await apiFetch<WorkComment>(
      `/works/${props.workSlug}/comments/${comment.id}`,
      {
        method: 'PATCH',
        body: {
          content: editedContent.value,
          visibility: editedVisibility.value,
          spoiler: editedSpoiler.value
        }
      }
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

// Deleting cannot be undone: a published comment may already have been read and answered
function askDeleteComment(comment: WorkComment) {
  commentToDelete.value = comment;
  isDeleteModalOpen.value = true;
}

function confirmDeleteComment() {
  if (commentToDelete.value) handleDeleteComment(commentToDelete.value);
}

function openReportModal(comment: WorkComment) {
  reportedComment.value = comment;
  isReportModalOpen.value = true;
}

function markAsReported(comment: WorkComment) {
  reportedCommentIds.value = new Set(reportedCommentIds.value).add(comment.id);
}
</script>

<template>
  <section class="app-container mb-8 pt-2">
    <div class="border-border mb-6 gap-6 border-t pt-12">
      <p class="subtext mb-1">Espace membres</p>

      <div class="mb-4 flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
        <h2 class="heading-2 font-bold">Commentaires</h2>
        <span v-if="!loading && count" class="shrink-0 text-sm whitespace-nowrap text-gray-400">
          {{ count }} commentaire{{ count > 1 ? 's' : '' }}
        </span>
      </div>
    </div>

    <p v-if="!currentUser" class="mb-6 text-sm text-gray-300">
      Connectez-vous pour ajouter un commentaire
    </p>

    <form v-else class="mb-6" @submit.prevent="handleCommentSubmit">
      <LazyFormTextEditor v-model="comment" spoiler />

      <CommentVisibilityFields
        v-model:visibility="visibility"
        v-model:spoiler="spoiler"
        class="mt-4"
      />

      <UButton type="submit" class="mt-4" :loading="isCommentSaving" :disabled="isCommentSaving">
        {{ visibility === 'public' ? 'Publier' : 'Enregistrer' }}
      </UButton>
    </form>

    <div v-if="loading" class="text-sm text-gray-300">Chargement des commentaires...</div>

    <div
      v-else-if="!comments.length"
      class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
    >
      <UIcon name="lucide:messages-square" class="mb-8 h-9 w-9" />

      <p class="mb-2 text-lg font-bold text-gray-300">Aucun commentaire pour le moment</p>
      <p class="mb-8 text-sm text-gray-400">
        {{
          isAuthenticated
            ? 'Ajoutez votre premier commentaire pour commencer la discussion.'
            : 'Les commentaires publiés par les membres apparaîtront ici.'
        }}
      </p>
    </div>

    <div v-else class="space-y-4">
      <CommentCard
        v-for="comment in comments"
        :key="comment.id"
        :comment="comment"
        :is-own="comment.own"
        :editing="editingComment?.id === comment.id"
        :can-report="isAuthenticated && !comment.own"
        :reported="reportedCommentIds.has(comment.id)"
        @edit="startEditComment(comment)"
        @delete="askDeleteComment(comment)"
        @report="openReportModal(comment)"
      >
        <template #edit>
          <form @submit.prevent="handleEditSubmit(comment)">
            <LazyFormTextEditor v-model="editedContent" spoiler />

            <CommentVisibilityFields
              v-model:visibility="editedVisibility"
              v-model:spoiler="editedSpoiler"
              :moderated="comment.moderated"
              class="mt-4"
            />

            <div class="mt-4 flex items-center gap-2">
              <UButton type="submit" :loading="isCommentSaving">Enregistrer</UButton>
              <UButton variant="ghost" @click="cancelEditComment">Annuler</UButton>
            </div>
          </form>
        </template>
      </CommentCard>

      <div v-if="hasMore" class="flex justify-center pt-2">
        <UButton
          variant="outline"
          color="neutral"
          :loading="loadingMore"
          :disabled="loadingMore"
          @click="emit('load-more')"
        >
          Afficher plus de commentaires ({{ count - comments.length }})
        </UButton>
      </div>
    </div>

    <ConfirmModal
      v-model:open="isDeleteModalOpen"
      title="Supprimer ce commentaire ?"
      description="Le commentaire sera définitivement supprimé. Cette action est irréversible."
      confirm-label="Supprimer"
      @confirm="confirmDeleteComment"
    />

    <ReportCommentModal
      v-model:open="isReportModalOpen"
      :comment="reportedComment"
      :work-slug="workSlug"
      @reported="markAsReported"
    />
  </section>
</template>
