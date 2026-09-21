<!-- Modal to add a work to a list, from the work show page -->
<script setup lang="ts">
import type { List } from '~/types/list';
import { workTypeLabels, type Work } from '~/types/work';
import ListForm from '~/pages/profile/-components/ListForm.vue';

const props = defineProps<{ work: Work }>();
const open = defineModel<boolean>('open', { default: false });

const { removeWorkFromList, addWorkToList } = useWorkList();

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

watch(open, (isOpen) => {
  if (!isOpen) return;

  selectedListSlugs.value = lists.value
    .filter((list) => list.work_slugs?.includes(props.work.slug))
    .map((list) => list.slug);
  showListForm.value = false;
});

function toggleList(listSlug: string) {
  selectedListSlugs.value = selectedListSlugs.value.includes(listSlug)
    ? selectedListSlugs.value.filter((slug) => slug !== listSlug)
    : [...selectedListSlugs.value, listSlug];
}

function worksCountLabel(count: number) {
  return `${count} œuvre${count > 1 ? 's' : ''}`;
}

async function saveLists() {
  isSaving.value = true;

  const changes = lists.value.flatMap((list) => {
    const wasSelected = list.work_slugs?.includes(props.work.slug) ?? false;
    const isSelected = selectedListSlugs.value.includes(list.slug);

    if (wasSelected === isSelected) return [];
    return [
      isSelected ? addWorkToList(list, props.work.slug) : removeWorkFromList(list, props.work.slug)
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
}
</script>

<template>
  <UModal v-model:open="open" :ui="{ content: 'sm:max-w-lg' }">
    <template #content>
      <div class="bg-surface-elevated border-border rounded-lg border p-7 sm:p-8">
        <div class="mb-6 flex items-center justify-between gap-4">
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

        <template v-if="!showListForm">
          <div class="border-border bg-surface mb-6 flex items-center gap-4 rounded-lg border p-3">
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

          <p class="mb-2 text-sm font-bold text-gray-400">Sélectionnez une ou plusieurs listes</p>

          <div class="flex max-h-66 flex-col gap-2 overflow-y-auto">
            <button
              v-for="list in lists"
              :key="list.slug"
              type="button"
              class="border-border bg-surface flex w-full items-center gap-3 rounded-lg border px-4 py-3 text-left transition-colors"
              :class="
                selectedListSlugs.includes(list.slug) &&
                'border-primary bg-primary/25 hover:bg-primary/30'
              "
              :aria-selected="selectedListSlugs.includes(list.slug)"
              @click="toggleList(list.slug)"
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
              v-if="!lists.length"
              class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
            >
              <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

              <p class="mb-2 font-bold text-gray-300">Vous n'avez pas encore de listes</p>
              <p class="mb-8 text-center text-sm text-pretty text-gray-300">
                Créez votre première liste et ajoutez-y vos contenus préférés.
              </p>
            </div>
          </div>

          <UButton icon="lucide:plus" variant="ghost" class="mt-7" @click="showListForm = true">
            Créer une nouvelle liste
          </UButton>

          <div class="mt-8 flex justify-end gap-3">
            <UButton color="neutral" variant="outline" @click="open = false"> Annuler </UButton>
            <UButton :loading="isSaving" :disabled="isSaving" @click="saveLists">
              Confirmer
            </UButton>
          </div>
        </template>

        <ListForm v-else class="p-0!" @created="onCreateList" @close="showListForm = false" />
      </div>
    </template>
  </UModal>
</template>
