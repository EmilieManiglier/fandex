<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import type { Franchise, FranchiseDetails, PaginatedFranchises } from '~/types/franchise';

const SEARCH_LIMIT = 20;

const props = defineProps<{
  franchise: FranchiseDetails;
}>();

const emit = defineEmits<{
  update: [franchise: FranchiseDetails];
}>();

const apiFetch = useApiFetchRaw();

const searchTerm = ref('');
const searchResults = ref<Franchise[]>([]);
const isSearching = ref(false);
const selectedSource = ref<Franchise | null>(null);
const confirmModalOpen = ref(false);
const isMerging = ref(false);

// The selected franchise stays in the candidates, otherwise its label (and the name in the confirmation)
// disappears when a later search does not return it
const candidates = computed(() => {
  const results = searchResults.value.filter(
    (candidate) =>
      candidate.slug !== props.franchise.slug && candidate.slug !== selectedSource.value?.slug
  );

  return selectedSource.value ? [selectedSource.value, ...results] : results;
});

const sourceOptions = computed(() =>
  candidates.value.map((candidate) => ({
    label: candidate.name,
    value: candidate.slug,
    description: `${candidate.works_count ?? 0} œuvre${(candidate.works_count ?? 0) > 1 ? 's' : ''}`
  }))
);

const sourceSlug = computed({
  get: () => selectedSource.value?.slug,
  set: (slug: string | undefined) => {
    selectedSource.value = candidates.value.find((candidate) => candidate.slug === slug) ?? null;
  }
});

const sourceName = computed(() => selectedSource.value?.name ?? '');

async function searchFranchises(term: string) {
  isSearching.value = true;
  try {
    const data = await apiFetch<PaginatedFranchises>('/franchises', {
      query: { search: term.trim() || undefined, limit: SEARCH_LIMIT }
    });
    // Ignores the responses of outdated searches
    if (term === searchTerm.value) searchResults.value = data.franchises;
  } catch {
    toast.error('Erreur lors de la recherche des franchises');
  } finally {
    isSearching.value = false;
  }
}

const searchFranchisesDebounced = useDebounceFn(searchFranchises, 300);

watch(searchTerm, (term) => searchFranchisesDebounced(term));

onMounted(() => searchFranchises(''));

async function merge() {
  if (!sourceSlug.value) return;

  isMerging.value = true;
  try {
    const franchise = await apiFetch<FranchiseDetails>(
      `/franchises/${props.franchise.slug}/merge`,
      {
        method: 'POST',
        body: { source_slug: sourceSlug.value }
      }
    );

    toast.success(`${sourceName.value} a été fusionnée dans ${franchise.name}`);
    selectedSource.value = null;
    emit('update', franchise);
    await searchFranchises(searchTerm.value);
  } catch {
    toast.error('Erreur lors de la fusion des franchises');
  } finally {
    isMerging.value = false;
  }
}
</script>

<template>
  <section class="border-border bg-surface-elevated space-y-6 rounded-lg border p-3">
    <div>
      <h2 class="text-xl font-bold">Fusionner une franchise</h2>
      <p class="text-sm">
        Les œuvres de la franchise choisie sont rattachées à {{ franchise.name }}, puis la franchise
        choisie est supprimée. Ses collections TMDB sont conservées : les prochains imports
        rejoindront cette franchise.
      </p>
    </div>

    <div class="flex flex-col gap-3 md:flex-row md:items-start">
      <USelectMenu
        v-model="sourceSlug"
        v-model:search-term="searchTerm"
        :items="sourceOptions"
        :loading="isSearching"
        value-key="value"
        ignore-filter
        placeholder="Choisir la franchise à fusionner"
        class="w-full"
      >
        <template #empty>Aucune franchise trouvée</template>
      </USelectMenu>

      <ConfirmModal
        v-model:open="confirmModalOpen"
        title="Fusionner ces franchises ?"
        :description="`Les œuvres de ${sourceName} seront rattachées à ${franchise.name} et ${sourceName} sera supprimée. Cette action est irréversible.`"
        confirm-label="Fusionner"
        @confirm="merge"
      >
        <UButton
          icon="material-symbols:merge"
          color="warning"
          :loading="isMerging"
          :disabled="!sourceSlug"
          class="shrink-0"
        >
          Fusionner
        </UButton>
      </ConfirmModal>
    </div>
  </section>
</template>
