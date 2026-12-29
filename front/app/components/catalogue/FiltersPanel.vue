<script setup lang="ts">
import type { CatalogueFilter, FilterState, WorkFacets } from '~/types/catalogue';
import FilterControl from './FilterControl.vue';
import RemoteFilterControl from './RemoteFilterControl.vue';

const {
  filters,
  facets = null,
  initialSection = null,
  bottomSheet = false
} = defineProps<{
  filters: CatalogueFilter[];
  // Counts of the applied filters, shown until the counts of the draft are loaded
  facets?: WorkFacets | null;
  // Section expanded when the panel opens (mobile shortcuts), the active ones are expanded too
  initialSection?: string | null;
  // Mobile: the panel slides from the bottom, otherwise from the right
  bottomSheet?: boolean;
}>();
const open = defineModel<boolean>('open', { default: false });

const MOBILE_OPTIONS_LIMIT = 6;

const singleFilter = computed(() => (filters.length === 1 ? filters[0]! : null));
const panelTitle = computed(() => singleFilter.value?.label ?? 'Tous les filtres');

function optionsLimitOf(filter: CatalogueFilter): number | null {
  return bottomSheet && filter.searchable && !singleFilter.value ? MOBILE_OPTIONS_LIMIT : null;
}

const { scope, filters: appliedFilters, applyFilters, apiQuery } = useCatalogueFilters();
const { optionsOf, optionCounts } = useCatalogueFilterOptions();
const apiFetch = useApiFetchRaw();
const panelComponent = computed(() =>
  bottomSheet ? resolveComponent('UDrawer') : resolveComponent('USlideover')
);

// The changes are only applied when the user confirms, the counts follow the draft meanwhile
const draft = ref<FilterState>({});
const draftFacets = ref<WorkFacets | null>(null);
const expandedSections = ref<string[]>([]);
let facetsTimeout: ReturnType<typeof setTimeout> | null = null;
let facetsController: AbortController | null = null;

// API params of the draft, for the options searched through the API
const draftQuery = computed(() => apiQuery(draft.value));
const draftCount = computed(() => draftFacets.value?.total ?? null);
// Without counts, every option would be offered for a moment (within a list, the empty ones are hidden)
const optionsFacets = computed(() => draftFacets.value ?? facets);
const hasDraftFilters = computed(() =>
  filters.some((filter) =>
    isFilterActive(filter, draft.value[filter.key] ?? emptyFilterValue(filter))
  )
);
const confirmLabel = computed(() => {
  if (draftCount.value === null) return 'Afficher les œuvres';
  if (draftCount.value === 0) return 'Aucune œuvre';
  return `Afficher ${draftCount.value} œuvre${draftCount.value > 1 ? 's' : ''}`;
});

watch(open, (isOpen) => {
  if (!isOpen) return;

  // The counts of a previous opening no longer match: the button stays neutral until the new ones
  draftFacets.value = null;
  draft.value = structuredClone(toRaw(appliedFilters.value));
  expandedSections.value = filters
    .filter(
      (filter) =>
        filter.key === initialSection || isFilterActive(filter, draft.value[filter.key] ?? null)
    )
    .map((filter) => filter.key);
  // Without any active filter, the first section is expanded to show the content of the panel
  if (!expandedSections.value.length && filters[0]) expandedSections.value = [filters[0].key];
});

watch(
  draft,
  (state) => {
    if (!open.value) return;
    if (facetsTimeout) clearTimeout(facetsTimeout);

    facetsTimeout = setTimeout(async () => {
      facetsController?.abort();
      const controller = new AbortController();
      facetsController = controller;
      try {
        draftFacets.value = await apiFetch<WorkFacets>('/works/facets', {
          query: apiQuery(state),
          signal: controller.signal
        });
      } catch {
        // An aborted request was replaced by a newer one, which sets the counts. A failed one leaves them
        // unknown: the counts of the previous draft (e.g. zero) must not prevent applying this one
        if (!controller.signal.aborted) draftFacets.value = null;
      }
    }, 250);
  },
  { deep: true }
);

onBeforeUnmount(() => {
  if (facetsTimeout) clearTimeout(facetsTimeout);
  facetsController?.abort();
});

function toggleSection(key: string) {
  expandedSections.value = expandedSections.value.includes(key)
    ? expandedSections.value.filter((item) => item !== key)
    : [...expandedSections.value, key];
}

function clearDraft() {
  draft.value = {
    ...draft.value,
    ...Object.fromEntries(filters.map((filter) => [filter.key, emptyFilterValue(filter)]))
  };
}

function confirm() {
  applyFilters(draft.value);
  open.value = false;
}

const panelUi = computed(() =>
  bottomSheet
    ? {
        content: 'bg-surface-elevated max-h-[85dvh]',
        body: 'overflow-y-auto px-4',
        footer: 'border-border border-t px-4 pt-3 pb-[calc(0.75rem+env(safe-area-inset-bottom))]'
      }
    : {
        content: 'bg-surface-elevated max-w-md',
        body: 'overflow-y-auto',
        footer: 'border-border border-t'
      }
);
</script>

<template>
  <component
    :is="panelComponent"
    v-model:open="open"
    :title="panelTitle"
    :description="scope ? 'Affiner les œuvres de la liste' : 'Affiner les œuvres du catalogue'"
    :ui="panelUi"
  >
    <template #body>
      <div class="divide-border flex flex-col divide-y">
        <section v-for="filter in filters" :key="filter.key">
          <h3 v-if="!singleFilter">
            <button
              type="button"
              class="flex min-h-12 w-full items-center justify-between gap-2 py-3 text-left font-semibold"
              :aria-expanded="expandedSections.includes(filter.key)"
              :aria-controls="`filter-section-${filter.key}`"
              @click="toggleSection(filter.key)"
            >
              <span class="flex items-center gap-2">
                {{ filter.label }}
                <span
                  v-if="isFilterActive(filter, draft[filter.key] ?? emptyFilterValue(filter))"
                  class="bg-primary size-2 rounded-full"
                  aria-label="Filtre actif"
                />
              </span>
              <UIcon
                name="lucide:chevron-down"
                class="size-5 shrink-0 text-gray-400 transition-transform"
                :class="{ 'rotate-180': expandedSections.includes(filter.key) }"
              />
            </button>
          </h3>

          <div
            v-show="singleFilter || expandedSections.includes(filter.key)"
            :id="`filter-section-${filter.key}`"
            class="pb-4"
            :class="{ 'pt-4': singleFilter }"
          >
            <p
              v-if="filter.description && filter.selection !== 'toggle'"
              class="mb-2 text-xs text-gray-300"
            >
              {{ filter.description }}
            </p>
            <RemoteFilterControl
              v-if="filter.remoteOptions"
              v-model="draft[filter.key]!"
              :filter="filter"
              :query="draftQuery"
              :active="open && (!!singleFilter || expandedSections.includes(filter.key))"
              :class="{ 'max-h-80 overflow-y-auto': !bottomSheet }"
            />
            <FilterControl
              v-else
              v-model="draft[filter.key]!"
              :filter="filter"
              :options="optionsOf(filter)"
              :counts="optionCounts(filter, optionsFacets)"
              :options-limit="optionsLimitOf(filter)"
              :class="{ 'max-h-80 overflow-y-auto': filter.searchable && !bottomSheet }"
            />
          </div>
        </section>
      </div>
    </template>

    <template #footer>
      <div class="flex w-full items-center gap-3">
        <UButton
          color="neutral"
          variant="ghost"
          class="min-h-11"
          :disabled="!hasDraftFilters"
          @click="clearDraft"
        >
          Effacer
        </UButton>
        <UButton
          color="primary"
          class="min-h-11 grow"
          block
          :disabled="draftCount === 0"
          @click="confirm"
        >
          {{ confirmLabel }}
        </UButton>
      </div>
    </template>
  </component>
</template>
