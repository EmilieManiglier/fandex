<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { FranchiseDetails } from '~/types/franchise';
import { workTypeLabels, type WorkSuggestion, type WorkSuggestions } from '~/types/work';
import { ROUTES } from '~/constants/routeNames';

type WorkOption = WorkSuggestion & {
  label: string;
  description: string;
  avatar?: { src: string; alt: string };
};

const MIN_SEARCH_LENGTH = 2;
const SEARCH_LIMIT = 15;

const props = defineProps<{
  franchise: FranchiseDetails;
}>();

const emit = defineEmits<{
  update: [franchise: FranchiseDetails];
}>();

const apiFetch = useApiFetchRaw();

const searchTerm = ref('');
const searchResults = ref<WorkSuggestion[]>([]);
const isSearching = ref(false);
const selectedWorks = ref<WorkOption[]>([]);
const isAdding = ref(false);
const removingSlug = ref<string | null>(null);
// Each response replaces the whole franchise: mutations run one at a time,
// otherwise an older response arriving last would restore an outdated list and count
const isMutating = computed(() => isAdding.value || removingSlug.value !== null);

const linkedWorkIds = computed(() => new Set(props.franchise.works.map((work) => work.id)));

// Selected works stay in the items, otherwise their label disappears when the search changes
const workOptions = computed<WorkOption[]>(() => {
  const selectedIds = new Set(selectedWorks.value.map((work) => work.id));
  const candidates = searchResults.value
    .filter((work) => !linkedWorkIds.value.has(work.id) && !selectedIds.has(work.id))
    .map(toWorkOption);

  return [...selectedWorks.value, ...candidates];
});

function toWorkOption(work: WorkSuggestion): WorkOption {
  return {
    ...work,
    label: work.title,
    description: workDescription(work),
    avatar: work.poster ? { src: work.poster, alt: work.title } : undefined
  };
}

function workDescription(work: WorkSuggestion) {
  const year = work.release_year || work.release_date?.slice(0, 4);
  return [workTypeLabels[work.work_type], year].filter(Boolean).join(' · ');
}

async function searchWorks(term: string) {
  if (term.trim().length < MIN_SEARCH_LENGTH) {
    searchResults.value = [];
    return;
  }

  isSearching.value = true;
  try {
    const data = await apiFetch<WorkSuggestions>('/works/suggestions', {
      query: { search: term.trim(), limit: SEARCH_LIMIT, all_content: true }
    });
    // Ignores the responses of outdated searches
    if (term === searchTerm.value) searchResults.value = data.works;
  } catch {
    toast.error('Erreur lors de la recherche des œuvres');
  } finally {
    isSearching.value = false;
  }
}

const searchWorksDebounced = useDebounceFn(searchWorks, 300);

watch(searchTerm, (term) => searchWorksDebounced(term));

async function addWorks() {
  if (!selectedWorks.value.length || isMutating.value) return;

  isAdding.value = true;
  try {
    const franchise = await apiFetch<FranchiseDetails>(
      `/franchises/${props.franchise.slug}/works`,
      {
        method: 'POST',
        body: { work_ids: selectedWorks.value.map((work) => work.id) }
      }
    );

    toast.success(
      selectedWorks.value.length > 1
        ? `${selectedWorks.value.length} œuvres ajoutées à la franchise`
        : 'Œuvre ajoutée à la franchise'
    );
    selectedWorks.value = [];
    emit('update', franchise);
  } catch {
    toast.error('Erreur lors de l’ajout des œuvres');
  } finally {
    isAdding.value = false;
  }
}

async function removeWork(work: WorkSuggestion) {
  if (isMutating.value) return;

  removingSlug.value = work.slug;
  try {
    const franchise = await apiFetch<FranchiseDetails>(
      `/franchises/${props.franchise.slug}/works/${work.slug}`,
      { method: 'DELETE' }
    );

    toast.success(`${work.title} retirée de la franchise`);
    emit('update', franchise);
  } catch {
    toast.error('Erreur lors du retrait de l’œuvre');
  } finally {
    removingSlug.value = null;
  }
}
</script>

<template>
  <section class="border-border bg-surface-elevated space-y-6 rounded-lg border p-3">
    <div>
      <h2 class="text-xl font-bold">Œuvres de la franchise ({{ franchise.works_count }})</h2>
      <p class="subtext">Les saisons suivent leur œuvre principale et ne sont pas listées ici.</p>
    </div>

    <div class="flex flex-col gap-3 md:flex-row md:items-start">
      <USelectMenu
        v-model="selectedWorks"
        v-model:search-term="searchTerm"
        :items="workOptions"
        :loading="isSearching"
        by="id"
        multiple
        ignore-filter
        placeholder="Rechercher des œuvres à ajouter..."
        :search-input="{ placeholder: 'Titre de l’œuvre (2 caractères min.)' }"
        class="w-full"
      >
        <template #empty>
          {{
            searchTerm.trim().length < MIN_SEARCH_LENGTH
              ? 'Saisissez au moins 2 caractères'
              : 'Aucune œuvre trouvée'
          }}
        </template>
      </USelectMenu>

      <UButton
        icon="material-symbols:add-rounded"
        :loading="isAdding"
        :disabled="!selectedWorks.length || (isMutating && !isAdding)"
        class="shrink-0"
        @click="addWorks"
      >
        Ajouter{{ selectedWorks.length ? ` (${selectedWorks.length})` : '' }}
      </UButton>
    </div>

    <p v-if="!franchise.works.length" class="py-6 text-center text-gray-300">
      Aucune œuvre dans cette franchise
    </p>

    <ul v-else class="divide-border divide-y">
      <li
        v-for="work in franchise.works"
        :key="work.slug"
        class="flex items-center justify-between gap-3 py-2"
      >
        <NuxtLink
          :to="`${ROUTES.adminWorks}/${work.slug}`"
          class="flex min-w-0 items-center gap-3 hover:underline"
        >
          <img
            v-if="work.poster"
            :src="work.poster"
            :alt="work.title"
            class="h-12 w-8 shrink-0 rounded object-cover"
          />
          <span class="min-w-0">
            <span class="block truncate font-medium">{{ work.title }}</span>
            <span class="subtext block">{{ workDescription(work) }}</span>
          </span>
        </NuxtLink>

        <UTooltip text="Retirer de la franchise" :delay-duration="0">
          <UButton
            icon="material-symbols:link-off"
            variant="ghost"
            color="error"
            size="sm"
            :aria-label="`Retirer ${work.title} de la franchise`"
            :loading="removingSlug === work.slug"
            :disabled="isMutating && removingSlug !== work.slug"
            @click="removeWork(work)"
          />
        </UTooltip>
      </li>
    </ul>
  </section>
</template>
