<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import type { CommentVisibility, WorkComment } from '~/types/work';
import CommentCard from './CommentCard.vue';
import CommentForm from './CommentForm.vue';
import DetailSection from './DetailSection.vue';
import ReportCommentModal from './ReportCommentModal.vue';

const props = defineProps<{
  comments: WorkComment[];
  // Total of the comments readable by the user, the not yet loaded ones included
  count: number;
  hasMore: boolean;
  workSlug: string;
  workTitle: string;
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

const comment = ref('');
const visibility = ref<CommentVisibility>('private');
const spoiler = ref(false);
const isCommentSaving = ref(false);
const isFormOpen = ref(false);

const editingComment = ref<WorkComment | null>(null);
const editedContent = ref('');
const editedVisibility = ref<CommentVisibility>('private');
const editedSpoiler = ref(false);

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
    resetCommentForm();
  } catch {
    toast.error('Impossible d’enregistrer le commentaire');
  } finally {
    isCommentSaving.value = false;
  }
}

function resetCommentForm() {
  comment.value = '';
  visibility.value = 'private';
  spoiler.value = false;
  isFormOpen.value = false;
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

// A private comment becomes public without its spoiler warning, which is for the public ones only
async function handleToggleVisibility(comment: WorkComment) {
  if (!isAuthenticated.value || isCommentSaving.value) return;

  const visibility: CommentVisibility = comment.visibility === 'public' ? 'private' : 'public';

  isCommentSaving.value = true;
  try {
    const updatedComment = await apiFetch<WorkComment>(
      `/works/${props.workSlug}/comments/${comment.id}`,
      { method: 'PATCH', body: { visibility, spoiler: visibility === 'public' && comment.spoiler } }
    );

    emit('comment-updated', updatedComment);
  } catch {
    toast.error('Impossible de modifier le commentaire');
  } finally {
    isCommentSaving.value = false;
  }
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
  <DetailSection
    id="work-comments"
    eyebrow="Espace membres"
    title="Commentaires"
    :meta="!loading && count ? `${count} commentaire${count > 1 ? 's' : ''}` : null"
  >
    <p
      v-if="!currentUser"
      class="border-border bg-surface-elevated rounded-[14px] border px-4.5 py-4"
    >
      <LoginLink /> pour donner votre avis.
    </p>

    <CommentForm
      v-else-if="isFormOpen"
      v-model:content="comment"
      v-model:visibility="visibility"
      v-model:spoiler="spoiler"
      :saving="isCommentSaving"
      @submit="handleCommentSubmit"
      @cancel="isFormOpen = false"
    />

    <button
      v-else
      type="button"
      class="border-border-strong bg-surface-elevated hover:border-primary flex min-h-16 w-full cursor-pointer items-center gap-3.5 rounded-[14px] border py-2.75 ps-3 pe-4 text-left text-sm! text-gray-300 transition-colors"
      @click="isFormOpen = true"
    >
      <UserAvatar :user="currentUser" small aria-hidden="true" />
      <span class="min-w-0 flex-1">Qu’avez-vous pensé de {{ workTitle }} ?</span>
      <span class="text-primary font-semibold">Écrire</span>
    </button>

    <p v-if="loading" class="mt-5 text-gray-400">Chargement des commentaires...</p>

    <p v-else-if="!comments.length" class="mt-5 text-gray-400">
      {{
        isAuthenticated
          ? 'Aucun commentaire pour le moment. Le vôtre sera le premier.'
          : 'Les commentaires publiés par les membres apparaîtront ici.'
      }}
    </p>

    <template v-else>
      <ul class="mt-1.5">
        <CommentCard
          v-for="comment in comments"
          :key="comment.id"
          :comment="comment"
          :is-own="comment.own"
          :editing="editingComment?.id === comment.id"
          :can-report="isAuthenticated && !comment.own"
          :reported="reportedCommentIds.has(comment.id)"
          @edit="startEditComment(comment)"
          @delete="handleDeleteComment(comment)"
          @report="openReportModal(comment)"
          @toggle-visibility="handleToggleVisibility(comment)"
        >
          <template #edit>
            <CommentForm
              v-model:content="editedContent"
              v-model:visibility="editedVisibility"
              v-model:spoiler="editedSpoiler"
              :moderated="comment.moderated"
              :saving="isCommentSaving"
              submit-label="Enregistrer"
              @submit="handleEditSubmit(comment)"
              @cancel="cancelEditComment"
            />
          </template>
        </CommentCard>
      </ul>

      <div v-if="hasMore" class="flex justify-center pt-6">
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
    </template>

    <ReportCommentModal
      v-model:open="isReportModalOpen"
      :comment="reportedComment"
      :work-slug="workSlug"
      @reported="markAsReported"
    />
  </DetailSection>
</template>
