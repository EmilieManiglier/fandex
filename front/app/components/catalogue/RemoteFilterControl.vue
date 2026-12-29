<script setup lang="ts">
import { SORT_OPTIONS } from '~/constants/catalogueFilters';
import type {
  CatalogueFilter,
  FilterOption,
  FilterValue,
  RemoteFilterOption
} from '~/types/catalogue';
import FilterCheckboxOption from './FilterCheckboxOption.vue';

type DisplayedOption = FilterOption & { count: number | null };
type CachedOptions = { data: RemoteFilterOption[]; expiresAt: number };

const {
  filter,
  query,
  active = true
} = defineProps<{
  filter: CatalogueFilter;
  // API params of the other filters (draft of the panel): the counts are computed among their works
  query: Record<string, string | string[]>;
  // The options are only loaded once the section is visible
  active?: boolean;
}>();
const value = defineModel<FilterValue>({ required: true });

const DEBOUNCE_DELAY = 250;
const CACHE_MAX_ENTRIES = 50;
const CACHE_TTL = 5 * 60 * 1000;
// The order of the works does not change the options, and some sorts make the API query heavier
const SORT_PARAMS = SORT_OPTIONS.flatMap((option) => Object.keys(option.params));

const apiFetch = useApiFetchRaw();
const { optionLabel } = useCatalogueFilterOptions();
// Kept across the openings of the panel, which unmounts this component. Only filled on the client
const cache = useState<Record<string, CachedOptions>>('remote-filter-options', () => ({}));
// The counts depend on the content hidden by the preferences of the user
const { currentUser } = storeToRefs(useAuthStore());
const hiddenContentKey = computed(() => JSON.stringify(currentUser.value?.hidden_content ?? {}));

const term = ref('');
const options = ref<RemoteFilterOption[]>([]);
const isLoading = ref(false);
const hasError = ref(false);
let debounceTimeout: ReturnType<typeof setTimeout> | null = null;
let controller: AbortController | null = null;

const selectedValues = computed(() => (value.value as string[] | null) ?? []);
const ignoredParams = computed(() => [
  ...filter.params.flatMap((param) => [param, `${param}[]`]),
  ...SORT_PARAMS
]);
// Checking an option must not reload the list (it would move under the cursor): only the other filters do
const otherParams = computed(() =>
  Object.fromEntries(Object.entries(query).filter(([key]) => !ignoredParams.value.includes(key)))
);

// Selected values missing from the results (e.g. not matching the term) stay at the top, without count
const displayedOptions = computed<DisplayedOption[]>(() => {
  const missing = selectedValues.value
    .filter((selected) => !options.value.some((option) => option.value === selected))
    .map((selected) => ({ value: selected, label: optionLabel(filter, selected), count: null }));
  return [...missing, ...options.value];
});

const statusMessage = computed(() => {
  if (isLoading.value) return 'Chargement des options…';
  if (hasError.value) return 'Impossible de charger les options.';
  return `${options.value.length} option${options.value.length > 1 ? 's' : ''}`;
});

function cachedOptions(key: string): RemoteFilterOption[] | null {
  const entry = cache.value[key];
  return entry && entry.expiresAt > Date.now() ? entry.data : null;
}

function cacheOptions(key: string, data: RemoteFilterOption[]) {
  // Object keys keep their insertion order: the oldest entries are dropped when full
  const entries = Object.entries(cache.value).slice(-(CACHE_MAX_ENTRIES - 1));
  cache.value = Object.fromEntries([
    ...entries,
    [key, { data, expiresAt: Date.now() + CACHE_TTL }]
  ]);
}

async function fetchOptions() {
  const requestQuery = {
    ...otherParams.value,
    [`${filter.params[0]}[]`]: selectedValues.value,
    term: term.value.trim() || undefined
  };
  const key = `${filter.remoteOptions}:${hiddenContentKey.value}:${JSON.stringify(requestQuery)}`;

  controller?.abort();
  const cached = cachedOptions(key);
  if (cached) {
    options.value = cached;
    hasError.value = false;
    isLoading.value = false;
    return;
  }

  const currentController = new AbortController();
  controller = currentController;
  isLoading.value = true;

  try {
    options.value = await apiFetch<RemoteFilterOption[]>(filter.remoteOptions!, {
      query: requestQuery,
      signal: currentController.signal
    });
    hasError.value = false;
    cacheOptions(key, options.value);
  } catch {
    // An aborted request was replaced by a newer one. A failed one must not leave outdated options
    if (!currentController.signal.aborted) {
      options.value = [];
      hasError.value = true;
    }
  } finally {
    if (controller === currentController) isLoading.value = false;
  }
}

function cancelScheduledFetch() {
  if (debounceTimeout) clearTimeout(debounceTimeout);
  debounceTimeout = null;
}

function scheduleFetch() {
  cancelScheduledFetch();
  if (active) debounceTimeout = setTimeout(fetchOptions, DEBOUNCE_DELAY);
}

// Debounced on activation too: the panel replaces its draft when it opens, which changes the other filters
watch([term, () => JSON.stringify(otherParams.value)], scheduleFetch);
watch(
  () => active,
  (isActive) => (isActive ? scheduleFetch() : cancelScheduledFetch()),
  { immediate: true }
);

onBeforeUnmount(() => {
  cancelScheduledFetch();
  controller?.abort();
});

function toggleOption(optionValue: string, checked: boolean) {
  value.value = checked
    ? [...selectedValues.value, optionValue]
    : selectedValues.value.filter((item) => item !== optionValue);
}
</script>

<template>
  <div>
    <UInput
      v-model="term"
      icon="lucide:search"
      :loading="isLoading"
      :placeholder="`Rechercher ${filter.label.toLowerCase()}…`"
      :aria-label="`Rechercher dans les options ${filter.label}`"
      size="sm"
      class="mb-2 w-full"
      :ui="{ base: 'pl-8!' }"
    />

    <p class="sr-only" aria-live="polite">{{ statusMessage }}</p>

    <p v-if="!term.trim() && options.length" class="mb-1 px-2 text-xs text-gray-400">
      Les plus fréquents
    </p>

    <ul class="flex flex-col" lang="en">
      <li v-for="option in displayedOptions" :key="option.value">
        <FilterCheckboxOption
          :model-value="selectedValues.includes(option.value)"
          :label="option.label"
          :count="option.count"
          @update:model-value="toggleOption(option.value, $event)"
        />
      </li>
      <li v-if="hasError" class="px-2 py-3 text-sm text-gray-300" lang="fr">
        Impossible de charger les options.
      </li>
      <li
        v-else-if="!isLoading && !displayedOptions.length"
        class="px-2 py-3 text-sm text-gray-300"
        lang="fr"
      >
        Aucune option ne correspond.
      </li>
    </ul>
  </div>
</template>
