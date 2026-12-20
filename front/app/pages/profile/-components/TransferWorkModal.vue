<!-- Modal to move or copy a work of a list to one or more other lists of the current user -->
<script setup lang="ts">
import ListPicker from '~/components/list/ListPicker.vue';
import ListForm from './ListForm.vue';
import { defaultListLabel, type List } from '~/types/list';
import { workTypeLabels, type Work } from '~/types/work';
import type { WorkTransferMode } from '~/composables/useWorkList';

const { list, work, mode } = defineProps<{
  // List holding the work: a move removes it from there, a copy keeps it
  list: List;
  work: Work | null;
  mode: WorkTransferMode;
}>();
const emit = defineEmits<{ transferred: [] }>();
const open = defineModel<boolean>('open', { default: false });

const apiFetch = useApiFetchRaw();
const { transferWork } = useWorkList();
const { setListsCount } = useListsCount();

const lists = ref<List[]>([]);
const isLoading = ref(false);
const selectedSlugs = ref<string[]>([]);
const showListForm = ref(false);
const isTransferring = ref(false);

const isMove = computed(() => mode === 'move');
const sourceLabel = computed(() => defaultListLabel(list, work?.work_type));

// The other lists of the user: the default ones keep the API order, so they always show at the same place
const targetLists = computed(() => lists.value.filter((other) => other.slug !== list.slug));

// A copy cannot reach the exclusive default list of the source ("À voir" / "Vu"): the work would leave the source
function isExclusiveOfSource(other: List): boolean {
  return (
    mode === 'copy' &&
    list.is_auto_list &&
    other.is_auto_list &&
    list.exclusive_list_slug === other.slug
  );
}

const disabledHints = computed<Record<string, string>>(() =>
  Object.fromEntries(
    targetLists.value.flatMap((other) => {
      if (work && other.work_slugs?.includes(work.slug))
        return [[other.slug, 'Contient déjà cette œuvre']];
      if (isExclusiveOfSource(other))
        return [[other.slug, `Incompatible avec « ${sourceLabel.value} »`]];
      return [];
    })
  )
);
// Adding the work to "À voir" removes it from "Vu" (and the opposite): told before it happens
const warnings = computed<Record<string, string>>(() =>
  Object.fromEntries(
    targetLists.value.flatMap((other) => {
      if (!work || !other.is_auto_list || other.slug in disabledHints.value) return [];

      const counterpart = lists.value.find(
        (candidate) => candidate.is_auto_list && candidate.slug === other.exclusive_list_slug
      );
      if (!counterpart?.work_slugs?.includes(work.slug)) return [];
      // Leaving the source is the point of a move
      if (counterpart.slug === list.slug) return [];
      return [[other.slug, `La retirera de « ${defaultListLabel(counterpart, work.work_type)} »`]];
    })
  )
);

const selectedLists = computed(() =>
  targetLists.value
    .filter((other) => selectedSlugs.value.includes(other.slug))
    .map((other) => ({ ...other, name: defaultListLabel(other, work?.work_type) }))
);

async function loadLists() {
  isLoading.value = true;
  try {
    const data = await apiFetch<{ lists: List[] }>('/lists', {
      query: { view: 'with_work_slugs' }
    });
    lists.value = data.lists;
    setListsCount(data.lists.length);
  } finally {
    isLoading.value = false;
  }
}

// Lists are only loaded when the modal opens: one modal serves every work of the page
watch(open, async (isOpen) => {
  if (!isOpen) return;

  selectedSlugs.value = [];
  showListForm.value = false;
  await loadLists();
});

async function onCreateList() {
  const knownSlugs = new Set(lists.value.map((other) => other.slug));
  showListForm.value = false;
  await loadLists();

  // The new list is picked right away: it was created to receive the work
  const createdSlugs = lists.value
    .map((other) => other.slug)
    .filter((slug) => !knownSlugs.has(slug));
  selectedSlugs.value = [...selectedSlugs.value, ...createdSlugs];
}

async function confirmTransfer() {
  if (!work || !selectedLists.value.length) return;

  isTransferring.value = true;
  const transferred = await transferWork(mode, list, work.slug, selectedLists.value);
  isTransferring.value = false;
  if (!transferred) return;

  open.value = false;
  emit('transferred');
}
</script>

<template>
  <UModal v-model:open="open" :ui="{ content: 'sm:max-w-lg' }">
    <template #content>
      <div
        class="bg-surface-elevated border-border flex max-h-[calc(100dvh-2rem)] min-h-0 flex-col rounded-lg border"
      >
        <div
          class="flex shrink-0 items-center justify-between gap-4 px-4 pt-4 pb-3 sm:px-6 sm:pt-5"
        >
          <h2 class="title-md font-bold">
            <template v-if="showListForm">Créer une nouvelle liste</template>
            <template v-else>{{ isMove ? 'Déplacer vers…' : 'Copier vers…' }}</template>
          </h2>
          <UButton
            color="neutral"
            variant="outline"
            icon="lucide:x"
            square
            aria-label="Fermer"
            @click="open = false"
          />
        </div>

        <div class="min-h-0 flex-1 overflow-y-auto px-4 pb-4 sm:px-6">
          <ListForm
            v-if="showListForm"
            class="p-0!"
            @created="onCreateList"
            @close="showListForm = false"
          />

          <template v-else-if="work">
            <div
              class="border-border bg-surface mb-2 flex items-center gap-4 rounded-lg border p-3"
            >
              <WorkPoster
                :src="work.poster"
                :alt="work.title"
                width="52"
                height="72"
                class="h-18 w-13 shrink-0 rounded object-cover"
              >
                <template #fallback>
                  <div
                    class="bg-surface-light flex h-18 w-13 shrink-0 items-center justify-center rounded"
                  >
                    <UIcon name="lucide:image-off" class="size-5 text-gray-400" />
                  </div>
                </template>
              </WorkPoster>
              <div class="min-w-0">
                <p class="truncate font-bold">{{ work.title }}</p>
                <UBadge
                  :color="workTypeColor(work.work_type)"
                  variant="subtle"
                  size="sm"
                  class="mt-2"
                >
                  {{ workTypeLabels[work.work_type] }}
                </UBadge>
              </div>
            </div>

            <p class="mb-5 text-sm text-gray-300">
              <template v-if="isMove">
                L'œuvre sera retirée de « {{ sourceLabel }} » et ajoutée aux listes choisies.
              </template>
              <template v-else>
                L'œuvre restera dans « {{ sourceLabel }} » et sera aussi ajoutée aux listes
                choisies.
              </template>
            </p>

            <p v-if="isLoading && !lists.length" class="text-sm text-gray-300">
              Chargement des listes…
            </p>
            <ListPicker
              v-else
              v-model="selectedSlugs"
              :lists="targetLists"
              :work-type="work.work_type"
              :disabled-hints="disabledHints"
              :warnings="warnings"
            >
              <template #empty>
                <p class="mb-8 text-center text-sm text-pretty text-gray-300">
                  Vous n'avez pas d'autre liste. Créez-en une pour y
                  {{ isMove ? 'déplacer' : 'copier' }} cette œuvre.
                </p>
              </template>
            </ListPicker>

            <UButton icon="lucide:plus" variant="ghost" class="mt-4" @click="showListForm = true">
              Créer une nouvelle liste
            </UButton>
          </template>
        </div>

        <div
          v-if="!showListForm"
          class="border-border flex shrink-0 justify-end gap-3 border-t px-4 py-3 sm:px-6 sm:py-4"
        >
          <UButton color="neutral" variant="outline" @click="open = false">Annuler</UButton>
          <UButton
            :loading="isTransferring"
            :disabled="isTransferring || !selectedLists.length"
            @click="confirmTransfer"
          >
            {{ isMove ? 'Déplacer' : 'Copier' }}
          </UButton>
        </div>
      </div>
    </template>
  </UModal>
</template>
