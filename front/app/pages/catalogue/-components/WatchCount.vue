<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import { WATCHED_SLUG } from '~/types/list';
import { progressUnitByWorkType, type Work } from '~/types/work';

const MAX_WATCH_COUNT = 99;
// Rapid clicks on +/- are grouped into a single request
const SAVE_DELAY_MS = 600;

const props = defineProps<{ work: Work }>();

const apiFetch = useApiFetchRaw();

const isReadable = computed(() => progressUnitByWorkType[props.work.work_type] === 'chapter');
const label = computed(() => (isReadable.value ? 'Nombre de lectures' : 'Nombre de visionnages'));
const isEditable = computed(() => props.work.user_list_status === WATCHED_SLUG);

// Last value confirmed by the API, used to roll back the optimistic update on error
const savedCount = ref(props.work.user_watch_count ?? 1);
const count = ref(savedCount.value);
const isSaving = ref(false);

// Saves are sent one at a time, so that the last value entered is always the one saved
let hasPendingSave = false;

// The work is refreshed after other actions (e.g. a rating change): only synchronized without edit in progress
watch(
  () => props.work.user_watch_count,
  (value) => {
    if (isSaving.value || hasPendingSave || count.value !== savedCount.value) return;

    savedCount.value = value ?? 1;
    count.value = savedCount.value;
  }
);

async function saveCount() {
  if (isSaving.value) {
    hasPendingSave = true;
    return;
  }

  const value = count.value;
  if (value === savedCount.value) return;

  isSaving.value = true;

  try {
    const response = await apiFetch<{ count: number }>(`/works/${props.work.slug}/watch_count`, {
      method: 'PUT',
      body: { count: value }
    });
    savedCount.value = response.count;
  } catch (error) {
    if (count.value === value) count.value = savedCount.value;
    // The work left the watched list meanwhile (e.g. moved to the to watch list): its count became read-only
    if ((error as { statusCode?: number }).statusCode === 404) return;

    toast.error(`Impossible d’enregistrer le ${label.value.toLowerCase()}`);
  } finally {
    isSaving.value = false;
    if (hasPendingSave) {
      hasPendingSave = false;
      saveCount();
    }
  }
}

const debouncedSave = useDebounceFn(saveCount, SAVE_DELAY_MS);

function updateCount(value: number | null | undefined) {
  count.value = Math.min(Math.max(value ?? 1, 1), MAX_WATCH_COUNT);
  debouncedSave();
}
</script>

<template>
  <div class="flex w-full flex-col items-start gap-2">
    <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">{{ label }}</span>

    <p v-if="!isEditable" class="text-sm text-gray-300">
      Déjà {{ isReadable ? 'lu' : 'vu' }} {{ count }} fois
    </p>

    <div v-else class="flex items-center gap-3">
      <UInputNumber
        :model-value="count"
        :min="1"
        :max="MAX_WATCH_COUNT"
        :aria-label="label"
        class="w-32"
        @update:model-value="updateCount"
      />
      <span v-if="count > 1" class="text-sm text-gray-300">
        dont {{ count - 1 }} {{ isReadable ? 'relecture' : 'revisionnage'
        }}{{ count > 2 ? 's' : '' }}
      </span>
      <UIcon
        v-if="isSaving"
        name="i-lucide-loader-circle"
        class="size-4 shrink-0 animate-spin text-gray-300"
        aria-hidden="true"
      />
    </div>
  </div>
</template>
