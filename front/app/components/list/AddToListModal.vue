<!-- Modal to add a work to lists of the current user: a single one serves the whole app (see useAddToListModal) -->
<script setup lang="ts">
import { defaultListLabel, type List } from '~/types/list';
import { workTypeLabels } from '~/types/work';
import type { ListableWork } from '~/composables/useAddToListModal';
import ListPicker from '~/components/list/ListPicker.vue';
import ListForm from '~/pages/profile/-components/ListForm.vue';

const props = defineProps<{ work: ListableWork }>();

const open = defineModel<boolean>('open', { default: false });

const { removeWorkFromList, addWorkToList } = useWorkList();
const { setListsCount } = useListsCount();
const { notifySaved } = useAddToListModal();

// Loaded when the modal opens, so that the lists and their works are up to date
const { data: listsData, refresh: refreshLists } = useApiFetch<{ lists: List[] }>('/lists', {
  query: { view: 'with_work_slugs' },
  immediate: false
});

// On a season page, the user picks either the season or its whole main work
type ListedScope = 'season' | 'work';
const scope = ref<ListedScope>('season');
const scopeItems = [
  { label: 'Cette saison', value: 'season' },
  { label: 'L’œuvre entière', value: 'work' }
];
const listedWork = computed<ListableWork>(() =>
  scope.value === 'work' && props.work.parent_work ? props.work.parent_work : props.work
);
const isSeason = computed(() => !!listedWork.value.parent_work_id);

const lists = ref<List[]>([]);
const selectedListSlugs = ref<string[]>([]);
const showListForm = ref(false);
const isSaving = ref(false);

watchEffect(() => {
  const allLists = listsData.value?.lists || [];
  lists.value = [...allLists].sort((a, b) => {
    const aHasWork = a.work_slugs?.includes(listedWork.value.slug) ? 1 : 0;
    const bHasWork = b.work_slugs?.includes(listedWork.value.slug) ? 1 : 0;
    return bHasWork - aHasWork;
  });
});

// Default lists ("À voir", "Vu") keep the API order so they are always shown in the same place
const defaultLists = computed(() =>
  (listsData.value?.lists ?? []).filter((list) => list.is_auto_list)
);
const customLists = computed(() => lists.value.filter((list) => !list.is_auto_list));
const pickerLists = computed(() => [...defaultLists.value, ...customLists.value]);

watch(
  open,
  async (isOpen) => {
    if (!isOpen) return;

    showListForm.value = false;
    scope.value = 'season';
    selectedListSlugs.value = [];
    await refreshLists();
    selectSavedLists();
  },
  { immediate: true }
);

watch(scope, selectSavedLists);

function selectSavedLists() {
  selectedListSlugs.value = lists.value
    .filter((list) => list.work_slugs?.includes(listedWork.value.slug))
    .map((list) => list.slug);
}

// A season cannot be in a default list, nor in a list already holding its whole main work
const disabledHints = computed<Record<string, string>>(() => {
  if (!isSeason.value) return {};

  const mainWorkSlug = props.work.parent_work?.slug;
  return Object.fromEntries(
    lists.value.flatMap((list) => {
      if (list.is_auto_list) return [[list.slug, 'Réservée à l’œuvre entière']];
      if (mainWorkSlug && list.work_slugs?.includes(mainWorkSlug)) {
        return [[list.slug, 'Contient déjà l’œuvre entière']];
      }
      return [];
    })
  );
});

// Exclusivity only applies between two default lists: a custom list may reuse the slug of a deleted default list
function exclusiveListOf(list: List): List | undefined {
  if (!list.is_auto_list || !list.exclusive_list_slug) return undefined;

  return lists.value.find((other) => other.is_auto_list && other.slug === list.exclusive_list_slug);
}

function listLabel(list: List) {
  return defaultListLabel(list, listedWork.value.work_type);
}

function containsWork(list: List) {
  return list.work_slugs?.includes(listedWork.value.slug) ?? false;
}

function isBeingAdded(list: List) {
  return !containsWork(list) && selectedListSlugs.value.includes(list.slug);
}

async function saveLists() {
  isSaving.value = true;

  const changes = lists.value.flatMap((list) => {
    const wasSelected = containsWork(list);
    const isSelected = selectedListSlugs.value.includes(list.slug);
    // Adding the work to a default list makes the API remove it from its exclusive default list,
    // so the DELETE is only skipped when that counterpart is actually being added
    const exclusiveList = exclusiveListOf(list);
    const isRemovedByApi = !!exclusiveList && isBeingAdded(exclusiveList);
    const labelledList = { ...list, name: listLabel(list) };

    if (wasSelected === isSelected || (!isSelected && isRemovedByApi)) return [];
    return [
      isSelected
        ? addWorkToList(labelledList, listedWork.value.slug)
        : removeWorkFromList(labelledList, listedWork.value.slug)
    ];
  });

  await Promise.all(changes);
  if (changes.length) notifySaved();
  await refreshLists();
  isSaving.value = false;
  open.value = false;
}

async function onCreateList() {
  showListForm.value = false;
  await refreshLists();
  // Keeps the "Mes listes" counters of the navigation in sync with the new list
  if (listsData.value) setListsCount(listsData.value.lists.length);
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
            {{ showListForm ? 'Créer une nouvelle liste' : 'Ajouter à une liste' }}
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
          <template v-if="!showListForm">
            <UTabs
              v-if="work.parent_work"
              v-model="scope"
              :items="scopeItems"
              :content="false"
              size="sm"
              class="mb-4"
            />

            <div
              class="border-border bg-surface mb-5 flex items-center gap-4 rounded-lg border p-3"
            >
              <WorkPoster
                :src="listedWork.poster"
                :alt="listedWork.title"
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
                <p class="truncate font-bold">{{ listedWork.title }}</p>
                <UBadge
                  v-if="listedWork.work_type"
                  :color="workTypeColor(listedWork.work_type)"
                  variant="subtle"
                  size="sm"
                  class="mt-2"
                >
                  {{ workTypeLabels[listedWork.work_type] }}
                </UBadge>
              </div>
            </div>

            <ListPicker
              v-model="selectedListSlugs"
              :lists="pickerLists"
              :work-type="listedWork.work_type"
              :disabled-hints="disabledHints"
            />

            <UButton icon="lucide:plus" variant="ghost" class="mt-4" @click="showListForm = true">
              Créer une nouvelle liste
            </UButton>
          </template>

          <ListForm v-else class="p-0!" @created="onCreateList" @close="showListForm = false" />
        </div>

        <div
          v-if="!showListForm"
          class="border-border flex shrink-0 justify-end gap-3 border-t px-4 py-3 sm:px-6 sm:py-4"
        >
          <UButton color="neutral" variant="outline" @click="open = false"> Annuler </UButton>
          <UButton :loading="isSaving" :disabled="isSaving" @click="saveLists"> Confirmer </UButton>
        </div>
      </div>
    </template>
  </UModal>
</template>
