<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import {
  progressUnitByWorkType,
  progressUnitLabels,
  type Work,
  type WorkProgress
} from '~/types/work';

// Rapid clicks on +/- are grouped into a single request
const SAVE_DELAY_MS = 600;

const props = defineProps<{ work: Work }>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();
const { notifyWorkChanged } = useWorkChanged();

const unit = computed(() => progressUnitByWorkType[props.work.work_type]);
const unitLabels = computed(() => (unit.value ? progressUnitLabels[unit.value] : null));
// A count of 0 (e.g. an upcoming series) is unknown, like a missing one
const total = computed(() => {
  const count = unit.value === 'episode' ? props.work.episode_count : props.work.chapter_count;

  return count && count > 0 ? count : null;
});

// Last value confirmed by the API, used to roll back the optimistic update on error
const savedUnit = ref(props.work.user_progress?.current_unit ?? 0);
const currentUnit = ref(savedUnit.value);
const isSaving = ref(false);

// Set when the value changes while a request is in flight: saves are sent one at a time,
// so responses cannot arrive out of order and the last value entered is always the one saved
let hasPendingSave = false;

// The work can be refreshed while the user is editing (e.g. after a rating change) and return a progression
// older than the local one: the prop is only synchronized when there is no save in flight nor unsaved edit
watch(
  () => props.work.user_progress?.current_unit,
  (value) => {
    const hasUnsavedEdit = currentUnit.value !== savedUnit.value;
    if (isSaving.value || hasPendingSave || hasUnsavedEdit) return;

    savedUnit.value = value ?? 0;
    currentUnit.value = savedUnit.value;
  }
);

const percentage = computed(() =>
  total.value ? Math.min(100, Math.round((currentUnit.value / total.value) * 100)) : null
);
const isCompleted = computed(() => !!total.value && currentUnit.value >= total.value);

async function saveProgress() {
  if (isSaving.value) {
    hasPendingSave = true;
    return;
  }

  const value = currentUnit.value;
  if (value === savedUnit.value) return;

  isSaving.value = true;

  try {
    const progress = await apiFetch<WorkProgress>(`/works/${props.work.slug}/progress`, {
      method: 'PUT',
      body: { current_unit: value }
    });
    const justStarted = savedUnit.value === 0 && progress.current_unit > 0;
    const justCompleted =
      !!total.value && savedUnit.value < total.value && progress.current_unit >= total.value;
    savedUnit.value = progress.current_unit;

    // The API puts the work in "Vu" from the first episode or chapter, and again once the last one is reached:
    // the page reloads the work, so that the "À voir" / "Vu" buttons follow
    if (justStarted || justCompleted) {
      notifyWorkChanged(props.work);
    }
  } catch {
    // Only roll back when nothing newer was entered meanwhile, the pending save will retry it
    if (currentUnit.value === value) currentUnit.value = savedUnit.value;
    toast.error('Impossible d’enregistrer votre progression');
  } finally {
    isSaving.value = false;
    if (hasPendingSave) {
      hasPendingSave = false;
      saveProgress();
    }
  }
}

const debouncedSave = useDebounceFn(saveProgress, SAVE_DELAY_MS);

function updateProgress(value: number | null | undefined) {
  currentUnit.value = Math.max(0, value ?? 0);
  debouncedSave();
}

function markAsCompleted() {
  if (!total.value) return;

  updateProgress(total.value);
}
</script>

<template>
  <div v-if="unit && unitLabels" class="flex w-full flex-col items-start gap-2">
    <p v-if="!currentUser" class="text-sm">Connectez-vous pour suivre votre progression</p>

    <ClientOnly v-else>
      <div class="flex flex-wrap items-center gap-3">
        <span class="text-sm">{{ unitLabels.singular }}</span>
        <UInputNumber
          :model-value="currentUnit"
          :min="0"
          :max="total ?? undefined"
          :aria-label="`${unitLabels.singular} en cours`"
          class="w-32"
          @update:model-value="updateProgress"
        />
        <span class="text-sm text-gray-300">
          {{ total ? `/ ${total} ${unitLabels.plural}` : `${unitLabels.plural} (total inconnu)` }}
        </span>
      </div>

      <div v-if="percentage !== null" class="flex w-full items-center gap-3">
        <UProgress :model-value="percentage" :max="100" size="sm" class="flex-1" />
        <UIcon
          v-if="isSaving"
          name="i-lucide-loader-circle"
          class="size-4 animate-spin text-gray-300"
          aria-hidden="true"
        />
        <span v-else class="text-sm font-bold">{{ percentage }} %</span>
      </div>

      <UButton
        v-if="total && !isCompleted"
        size="xs"
        color="neutral"
        variant="ghost"
        icon="lucide:check-check"
        @click="markAsCompleted"
      >
        Marquer comme terminé
      </UButton>
      <span v-else-if="isCompleted" class="text-success flex items-center gap-1 text-sm">
        <UIcon name="lucide:circle-check" class="size-4" aria-hidden="true" />
        Terminé
      </span>
    </ClientOnly>
  </div>
</template>
