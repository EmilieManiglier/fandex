<!-- Modal to add a work to a list, from the work show page -->
<script setup lang="ts">
import { defaultListLabel, TO_WATCH_SLUG, WATCHED_SLUG, type List } from '~/types/list';
import { workTypeLabels, type Work } from '~/types/work';
import ListForm from '~/pages/profile/-components/ListForm.vue';

const props = defineProps<{ work: Work }>();

const defaultListIcons: Record<string, string> = {
  [TO_WATCH_SLUG]: 'lucide:clock',
  [WATCHED_SLUG]: 'lucide:circle-check'
};
const open = defineModel<boolean>('open', { default: false });

const { removeWorkFromList, addWorkToList } = useWorkList();
const { setListsCount } = useListsCount();

const { data: listsData, refresh: refreshLists } = await useApiFetch<{ lists: List[] }>('/lists', {
  query: { view: 'with_work_slugs' }
});

const lists = ref<List[]>([]);
const selectedListSlugs = ref<string[]>([]);
const showListForm = ref(false);
const isSaving = ref(false);

watchEffect(() => {
  const allLists = listsData.value?.lists || [];
  lists.value = [...allLists].sort((a, b) => {
    const aHasWork = a.work_slugs?.includes(props.work.slug) ? 1 : 0;
    const bHasWork = b.work_slugs?.includes(props.work.slug) ? 1 : 0;
    return bHasWork - aHasWork;
  });
});

// Default lists ("À voir", "Vu") keep the API order so they are always shown in the same place
const defaultLists = computed(() =>
  (listsData.value?.lists ?? []).filter((list) => list.is_auto_list)
);
const customLists = computed(() => lists.value.filter((list) => !list.is_auto_list));

watch(open, (isOpen) => {
  if (!isOpen) return;

  selectedListSlugs.value = lists.value
    .filter((list) => list.work_slugs?.includes(props.work.slug))
    .map((list) => list.slug);
  showListForm.value = false;
});

// Exclusivity only applies between two default lists: a custom list may reuse the slug of a deleted default list
function exclusiveListOf(list: List): List | undefined {
  if (!list.is_auto_list || !list.exclusive_list_slug) return undefined;

  return lists.value.find((other) => other.is_auto_list && other.slug === list.exclusive_list_slug);
}

function toggleList(list: List) {
  const exclusiveSlug = exclusiveListOf(list)?.slug;

  selectedListSlugs.value = selectedListSlugs.value.includes(list.slug)
    ? selectedListSlugs.value.filter((slug) => slug !== list.slug)
    : [...selectedListSlugs.value.filter((slug) => slug !== exclusiveSlug), list.slug];
}

function listLabel(list: List) {
  return defaultListLabel(list, props.work.work_type);
}

function worksCountLabel(count: number) {
  return `${count} œuvre${count > 1 ? 's' : ''}`;
}

function containsWork(list: List) {
  return list.work_slugs?.includes(props.work.slug) ?? false;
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
        ? addWorkToList(labelledList, props.work.slug)
        : removeWorkFromList(labelledList, props.work.slug)
    ];
  });

  await Promise.all(changes);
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
            <div
              class="border-border bg-surface mb-5 flex items-center gap-4 rounded-lg border p-3"
            >
              <NuxtImg
                v-if="work.poster"
                :src="work.poster"
                :alt="work.title"
                class="h-18 w-13 shrink-0 rounded object-cover"
              />
              <div
                v-else
                class="bg-surface-light flex h-18 w-13 shrink-0 items-center justify-center rounded"
              >
                <UIcon name="lucide:image-off" class="size-5 text-gray-400" />
              </div>
              <div class="min-w-0">
                <p class="truncate font-bold">{{ work.title }}</p>
                <UBadge
                  v-if="work.work_type"
                  :color="workTypeColor(work.work_type)"
                  variant="subtle"
                  size="sm"
                  class="mt-2"
                >
                  {{ workTypeLabels[work.work_type] }}
                </UBadge>
              </div>
            </div>

            <template v-if="defaultLists.length">
              <p class="mb-2 text-sm font-bold text-gray-400">Suivi</p>

              <div class="mb-5 grid grid-cols-2 gap-2">
                <button
                  v-for="list in defaultLists"
                  :key="list.slug"
                  type="button"
                  class="group border-border bg-surface flex w-full cursor-pointer items-center gap-3 rounded-lg border px-4 py-3 text-left transition-colors"
                  :class="
                    selectedListSlugs.includes(list.slug)
                      ? 'border-primary bg-primary/25 hover:bg-primary/30'
                      : 'hover:border-primary/60 hover:bg-primary/10'
                  "
                  :aria-pressed="selectedListSlugs.includes(list.slug)"
                  @click="toggleList(list)"
                >
                  <UIcon
                    :name="defaultListIcons[list.slug] ?? 'lucide:bookmark'"
                    class="size-5 shrink-0 transition-colors"
                    :class="
                      selectedListSlugs.includes(list.slug)
                        ? 'text-primary'
                        : 'group-hover:text-primary text-gray-400'
                    "
                  />
                  <span class="min-w-0">
                    <span class="block truncate text-sm">{{ listLabel(list) }}</span>
                    <span class="block text-xs text-gray-400">
                      {{ worksCountLabel(list.works_count) }}
                    </span>
                  </span>
                </button>
              </div>
            </template>

            <p class="mb-2 text-sm font-bold text-gray-400">Mes listes</p>

            <div class="flex flex-col gap-2">
              <button
                v-for="list in customLists"
                :key="list.slug"
                type="button"
                class="border-border bg-surface flex w-full items-center gap-3 rounded-lg border px-4 py-3 text-left transition-colors"
                :class="
                  selectedListSlugs.includes(list.slug) &&
                  'border-primary bg-primary/25 hover:bg-primary/30'
                "
                :aria-pressed="selectedListSlugs.includes(list.slug)"
                @click="toggleList(list)"
              >
                <span
                  class="border-border flex size-5 shrink-0 items-center justify-center rounded border"
                  :class="selectedListSlugs.includes(list.slug) && 'border-primary bg-primary'"
                >
                  <UIcon
                    v-if="selectedListSlugs.includes(list.slug)"
                    name="lucide:check"
                    class="size-3.5 text-white"
                  />
                </span>
                <span class="min-w-0">
                  <span class="block truncate text-sm">{{ list.name }}</span>
                  <span class="block text-xs text-gray-400">
                    {{ worksCountLabel(list.works_count) }}
                  </span>
                </span>
              </button>

              <div
                v-if="!customLists.length"
                class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
              >
                <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

                <p class="mb-2 font-bold text-gray-300">Vous n'avez pas encore de listes</p>
                <p class="mb-8 text-center text-sm text-pretty text-gray-300">
                  Créez votre première liste et ajoutez-y vos contenus préférés.
                </p>
              </div>
            </div>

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
